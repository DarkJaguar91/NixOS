# 2-in-1: iio-sensor-proxy exposes the accelerometer, ambient light and
# proximity sensors; GNOME uses it for auto-rotation and auto-brightness, and
# shows its on-screen keyboard in tablet mode (SW_TABLET_MODE from amd_sfh).
# libinput disables the keyboard/touchpad when folded, but not the keyboard
# backlight, so `tablet-kbd-backlight` switches it off in tablet mode and
# restores the previous level afterwards.
{
  flake.modules.nixos.PX13 =
    { pkgs, ... }:
    let
      tabletKbdBacklight =
        pkgs.writers.writePython3 "tablet-kbd-backlight"
          {
            libraries = [ pkgs.python3Packages.evdev ];
            flakeIgnore = [ "E501" ];
          }
          ''
            import fcntl
            import pathlib
            import sys

            import evdev
            from evdev import ecodes as e

            LEDS = list(pathlib.Path("/sys/class/leds").glob("*::kbd_backlight"))
            EVIOCGSW_8 = 0x8008451B  # _IOC(_IOC_READ, 'E', 0x1b, 8)


            def has_tablet_switch(dev):
                return e.SW_TABLET_MODE in dev.capabilities().get(e.EV_SW, [])


            dev = next(
                (d for d in map(evdev.InputDevice, evdev.list_devices()) if has_tablet_switch(d)),
                None,
            )
            if dev is None or not LEDS:
                sys.exit("no SW_TABLET_MODE device or kbd_backlight LED found")

            saved = {}


            def apply(tablet):
                for led in LEDS:
                    f = led / "brightness"
                    if tablet:
                        cur = int(f.read_text())
                        if cur > 0:
                            saved[led] = cur
                        f.write_text("0")
                    elif led in saved:
                        f.write_text(str(saved.pop(led)))


            buf = bytearray(8)
            fcntl.ioctl(dev.fd, EVIOCGSW_8, buf)
            apply(bool(buf[e.SW_TABLET_MODE // 8] >> (e.SW_TABLET_MODE % 8) & 1))

            for ev in dev.read_loop():
                if ev.type == e.EV_SW and ev.code == e.SW_TABLET_MODE:
                    apply(ev.value == 1)
          '';
    in
    {
      hardware.sensor.iio.enable = true;

      systemd.services.tablet-kbd-backlight = {
        description = "Keyboard backlight off in tablet mode";
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          ExecStart = tabletKbdBacklight;
          Restart = "always";
          RestartSec = 2;
        };
      };
    };
}
