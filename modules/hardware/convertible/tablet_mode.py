"""Follow the tablet-mode switch of a convertible laptop.

In tablet mode the built-in screen follows the accelerometer and the keyboard
backlight is off. Back in laptop mode, both return to how they were. The
on-screen keyboard only runs in tablet mode.
"""

import fcntl
import json
import os
import signal
import subprocess
import sys
from pathlib import Path

from gi.repository import Gio, GLib, GLibUnix

SW_TABLET_MODE = 1
EVIOCGSW = 0x8008451B  # reads the state of all switches into 8 bytes
RETRY_SECONDS = 2

# Which edge of the screen points up -> how to rotate the picture.
TRANSFORMS = {
    "normal": "normal",
    "left-up": "90",
    "bottom-up": "180",
    "right-up": "270",
}


def log(message):
    print(message, flush=True)


def connect(name, path, interface):
    return Gio.DBusProxy.new_for_bus_sync(
        Gio.BusType.SYSTEM, Gio.DBusProxyFlags.NONE, None, name, path, interface, None
    )


def call(proxy, method, args=None):
    """Call a D-Bus method. Returns its results, or None if it failed."""
    try:
        return proxy.call_sync(method, args, Gio.DBusCallFlags.NONE, 5000, None).unpack()
    except GLib.Error as error:
        log(f"{method} failed: {error.message}")
        return None


class Screen:
    """The built-in display."""

    def find(self):
        result = subprocess.run(
            ["wlr-randr", "--json"], capture_output=True, text=True, check=True, timeout=5
        )
        for output in json.loads(result.stdout):
            if output["name"].startswith("eDP-") and output["enabled"]:
                return output
        return None

    def rotate(self, transform):
        try:
            output = self.find()
            if output is None or output["transform"] == transform:
                return
            subprocess.run(
                ["wlr-randr", "--output", output["name"], "--transform", transform],
                check=True,
                timeout=5,
            )
            log(f"screen: {transform}")
        except (OSError, subprocess.SubprocessError, ValueError) as error:
            log(f"could not rotate the screen: {error}")


class Accelerometer:
    """Reports which way up the laptop is, while started."""

    def __init__(self, on_change):
        self.on_change = on_change
        self.active = False
        self.proxy = connect(
            "net.hadess.SensorProxy", "/net/hadess/SensorProxy", "net.hadess.SensorProxy"
        )
        self.proxy.connect("g-properties-changed", lambda *_: self.report())
        self.proxy.connect("notify::g-name-owner", lambda *_: self.claim())

    def start(self):
        self.active = True
        self.claim()

    def stop(self):
        self.active = False
        call(self.proxy, "ReleaseAccelerometer")

    def claim(self):
        # Also runs when the sensor service restarts, which forgets our claim.
        if self.active and self.proxy.get_name_owner():
            call(self.proxy, "ClaimAccelerometer")
            self.report()

    def report(self):
        value = self.proxy.get_cached_property("AccelerometerOrientation")
        if self.active and value is not None:
            self.on_change(value.unpack())


class KeyboardBacklight:
    def __init__(self):
        upower = connect(
            "org.freedesktop.UPower", "/org/freedesktop/UPower", "org.freedesktop.UPower"
        )
        found = call(upower, "EnumerateKbdBacklights")
        self.lights = [
            connect("org.freedesktop.UPower", path, "org.freedesktop.UPower.KbdBacklight")
            for path in (found[0] if found else [])
        ]
        self.saved = {}

    def off(self):
        for light in self.lights:
            level = call(light, "GetBrightness")
            if level and level[0] > 0:
                self.saved[light] = level[0]
                call(light, "SetBrightness", GLib.Variant("(i)", (0,)))

    def restore(self):
        for light, level in self.saved.items():
            call(light, "SetBrightness", GLib.Variant("(i)", (level,)))
        self.saved = {}


def set_keyboard(running):
    """Start or stop the on-screen keyboard, without waiting for it."""
    action = "start" if running else "stop"
    try:
        subprocess.run(
            ["systemctl", "--user", "--no-block", action, "tablet-keyboard.service"],
            check=True,
            timeout=5,
        )
    except (OSError, subprocess.SubprocessError) as error:
        log(f"could not {action} the on-screen keyboard: {error}")


class TabletSwitch:
    """Watches the switch, and finds it again if the device goes away."""

    def __init__(self, on_change):
        self.on_change = on_change
        self.open()

    def open(self):
        """Returns whether to try again, as GLib timers expect."""
        for capabilities in Path("/sys/class/input").glob("event*/device/capabilities/sw"):
            # Long masks are split into words, lowest last.
            if not int(capabilities.read_text().split()[-1], 16) >> SW_TABLET_MODE & 1:
                continue
            node = "/dev/input/" + capabilities.parts[4]
            try:
                fd = os.open(node, os.O_RDONLY | os.O_NONBLOCK | os.O_CLOEXEC)
            except OSError as error:
                log(f"could not open {node}: {error}")
                continue
            log(f"watching {node}")
            GLib.io_add_watch(
                fd,
                GLib.PRIORITY_DEFAULT,
                GLib.IOCondition.IN | GLib.IOCondition.HUP | GLib.IOCondition.ERR,
                self.on_ready,
            )
            self.read(fd)
            return GLib.SOURCE_REMOVE
        GLib.timeout_add_seconds(RETRY_SECONDS, self.open)
        return GLib.SOURCE_REMOVE

    def on_ready(self, fd, _condition):
        try:
            os.read(fd, 4096)  # only a wake-up; the real state is read below
            self.read(fd)
            return GLib.SOURCE_CONTINUE
        except BlockingIOError:
            return GLib.SOURCE_CONTINUE
        except OSError as error:
            log(f"lost the tablet-mode switch: {error}")
            os.close(fd)
            GLib.timeout_add_seconds(RETRY_SECONDS, self.open)
            return GLib.SOURCE_REMOVE

    def read(self, fd):
        state = bytearray(8)
        fcntl.ioctl(fd, EVIOCGSW, state)
        self.on_change(bool(state[0] >> SW_TABLET_MODE & 1))


class Convertible:
    def __init__(self):
        self.tablet = None  # unknown until the switch has been read
        self.screen = Screen()
        self.backlight = KeyboardBacklight()
        self.accelerometer = Accelerometer(self.on_orientation)

    def on_orientation(self, orientation):
        # Lying flat reports "undefined": keep the current rotation.
        if orientation in TRANSFORMS:
            self.screen.rotate(TRANSFORMS[orientation])

    def set_tablet(self, tablet):
        if tablet == self.tablet:
            return
        was_tablet = self.tablet
        self.tablet = tablet
        log("tablet mode" if tablet else "laptop mode")
        if tablet:
            self.backlight.off()
            self.accelerometer.start()
            set_keyboard(True)
        else:
            if was_tablet:
                self.accelerometer.stop()
                set_keyboard(False)
            self.backlight.restore()
            self.screen.rotate("normal")


def main():
    loop = GLib.MainLoop()
    convertible = Convertible()
    switch = TabletSwitch(convertible.set_tablet)
    for number in (signal.SIGTERM, signal.SIGINT):
        GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, number, loop.quit)
    loop.run()
    del switch
    if convertible.tablet:
        convertible.set_tablet(False)


if __name__ == "__main__":
    sys.exit(main())
