# 2-in-1 convertibles (360-degree hinge or detachable): screen auto-rotation
# and an on-screen keyboard. Neither umbriel nor noctalia handles these, so:
#
# - iio-sensor-proxy reads the accelerometer; the `auto-rotate` user service
#   follows its orientation and rotates the built-in panel through
#   wlr-output-management (wlr-randr), which umbriel supports at runtime.
#   Touch and stylus are mapped to the built-in panel and follow its
#   transform, so they need no recalibration.
#   `rotation-lock` toggles a lock (unlocking snaps back to the sensor).
# - squeekboard is the on-screen keyboard. It speaks input-method-v2 /
#   text-input-v3 (both offered by umbriel), so it unfolds by itself when a
#   text field gains focus and folds away when it loses it. It stays hidden
#   while GNOME's `screen-keyboard-enabled` is false, and the `tablet-mode`
#   user service sets that key to follow SW_TABLET_MODE, so the keyboard
#   only appears in tablet mode. `osk [show|hide|toggle]` forces it over
#   D-Bus (bind it to a key or a noctalia bar shortcut).
#   Apps need text-input-v3: GTK, Qt 6 and Firefox have it; Chromium and
#   Electron also need --enable-wayland-ime.
# - umbriel has no touchscreen gestures, so lisgd (`tablet-gestures`, run
#   only in tablet mode) reads the built-in touchscreen and drives
#   `umbriel msg`: swipe in from the top/bottom edge for the previous/next
#   workspace, three fingers up for the overview, down to close the window,
#   left/right to focus the window to the right/left (content follows the
#   fingers). lisgd doesn't grab the device, so the touches still reach the
#   window underneath. auto-rotate restarts it so gestures follow rotation.
#
# Keyboard/touchpad suppression when folded is libinput's job: it disables
# the built-in ones itself whenever the kernel reports SW_TABLET_MODE.
# libinput leaves the keyboard backlight alone, though, so the system
# `tablet-kbd-backlight` service switches every *::kbd_backlight LED off on
# entering tablet mode and restores the previous level on leaving it.
{
  flake.modules.nixos.convertible =
    { pkgs, lib, ... }:
    let
      panel = "eDP-1";
      lockFile = ''"''${XDG_RUNTIME_DIR:-/tmp}/rotation-lock"'';

      # iio-sensor-proxy orientations -> wl_output transforms. If the screen
      # turns the wrong way, swap the left-up/right-up values.
      autoRotate = pkgs.writeShellApplication {
        name = "auto-rotate";
        runtimeInputs = [
          pkgs.iio-sensor-proxy
          pkgs.wlr-randr
        ];
        text = ''
          # Lines look like "=== Has accelerometer (orientation: normal)" and
          # "    Accelerometer orientation changed: left-up".
          monitor-sensor --accel | while read -r line; do
            case "$line" in
              *orientation*) ;;
              *) continue ;;
            esac
            orientation=''${line##* }
            orientation=''${orientation%)}
            case "$orientation" in
              normal) transform=normal ;;
              bottom-up) transform=180 ;;
              left-up) transform=90 ;;
              right-up) transform=270 ;;
              *) continue ;;
            esac
            [ -e ${lockFile} ] && continue
            if wlr-randr --output ${panel} --transform "$transform"; then
              # lisgd reads the rotation only at startup
              systemctl --user try-restart tablet-gestures.service || true
            fi
          done
        '';
      };

      rotationLock = pkgs.writeShellApplication {
        name = "rotation-lock";
        runtimeInputs = [ pkgs.libnotify ];
        text = ''
          if [ -e ${lockFile} ]; then
            rm -f ${lockFile}
            # restart so the current orientation is applied straight away
            systemctl --user restart auto-rotate.service
            notify-send -t 1500 "Rotation unlocked"
          else
            touch ${lockFile}
            notify-send -t 1500 "Rotation locked"
          fi
        '';
      };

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

      # Runs in the user session (the udev rule below gives it read access to
      # the switch), flips the gsettings key squeekboard watches and starts or
      # stops the touchscreen gestures.
      tabletMode =
        pkgs.writers.writePython3 "tablet-mode"
          {
            libraries = [ pkgs.python3Packages.evdev ];
            flakeIgnore = [ "E501" ];
          }
          ''
            import fcntl
            import subprocess
            import sys

            import evdev
            from evdev import ecodes as e

            KEY = "/org/gnome/desktop/a11y/applications/screen-keyboard-enabled"
            EVIOCGSW_8 = 0x8008451B  # _IOC(_IOC_READ, 'E', 0x1b, 8)


            def has_tablet_switch(dev):
                return e.SW_TABLET_MODE in dev.capabilities().get(e.EV_SW, [])


            dev = next(
                (d for d in map(evdev.InputDevice, evdev.list_devices()) if has_tablet_switch(d)),
                None,
            )
            if dev is None:
                sys.exit("no readable SW_TABLET_MODE device found")


            def apply(tablet):
                subprocess.run(["${pkgs.dconf}/bin/dconf", "write", KEY, "true" if tablet else "false"], check=False)
                subprocess.run(
                    ["${pkgs.systemd}/bin/systemctl", "--user", "start" if tablet else "stop", "tablet-gestures.service"],
                    check=False,
                )


            buf = bytearray(8)
            fcntl.ioctl(dev.fd, EVIOCGSW_8, buf)
            apply(bool(buf[e.SW_TABLET_MODE // 8] >> (e.SW_TABLET_MODE % 8) & 1))

            for ev in dev.read_loop():
                if ev.type == e.EV_SW and ev.code == e.SW_TABLET_MODE:
                    apply(ev.value == 1)
          '';

      # lisgd on the built-in (non-USB) touchscreen. Size and rotation are
      # passed explicitly: lisgd's own Wayland probe reads only the first
      # output, once. Coordinates are in the panel's native orientation and
      # -o turns the gestures to match the current transform.
      tabletGestures = pkgs.writeShellApplication {
        name = "tablet-gestures";
        runtimeInputs = [
          pkgs.lisgd
          pkgs.wlr-randr
          pkgs.jq
          pkgs.systemd
        ];
        text = ''
          dev=""
          for e in /dev/input/event*; do
            props=$(udevadm info -q property "$e") || continue
            grep -qx 'ID_INPUT_TOUCHSCREEN=1' <<<"$props" || continue
            grep -qx 'ID_BUS=usb' <<<"$props" && continue
            dev=$e
            break
          done
          [ -n "$dev" ] || { echo "no built-in touchscreen found" >&2; exit 1; }

          panel=$(wlr-randr --json | jq -c '.[] | select(.name == "${panel}")')
          width=$(jq '.modes[] | select(.current) | .width' <<<"$panel")
          height=$(jq '.modes[] | select(.current) | .height' <<<"$panel")
          case $(jq -r '.transform' <<<"$panel") in
            90) orientation=3 ;;
            180) orientation=2 ;;
            270) orientation=1 ;;
            *) orientation=0 ;;
          esac

          msg="/run/current-system/sw/bin/umbriel msg"
          exec lisgd -d "$dev" -w "$width" -h "$height" -o "$orientation" -s 2 \
            -g "1,UD,T,*,R,$msg workspace-previous" \
            -g "1,DU,B,*,R,$msg workspace-next" \
            -g "3,DU,*,*,R,$msg overview-open" \
            -g "3,UD,*,*,R,$msg window-close" \
            -g "3,RL,*,*,R,$msg window-focus-right" \
            -g "3,LR,*,*,R,$msg window-focus-left"
        '';
      };

      osk = pkgs.writeShellApplication {
        name = "osk";
        runtimeInputs = [ pkgs.systemd ];
        text = ''
          osk=(sm.puri.OSK0 /sm/puri/OSK0 sm.puri.OSK0)
          case "''${1:-toggle}" in
            show) want=true ;;
            hide) want=false ;;
            *)
              if busctl --user get-property "''${osk[@]}" Visible | grep -q true; then
                want=false
              else
                want=true
              fi
              ;;
          esac
          busctl --user call "''${osk[@]}" SetVisible b "$want"
        '';
      };
    in
    {
      hardware.sensor.iio.enable = true;

      environment.systemPackages = [
        rotationLock
        osk
        pkgs.wlr-randr
      ];

      # Let the seat's active user read switch devices (lid, tablet mode) and
      # touchscreens so `tablet-mode` and `tablet-gestures` can run
      # unprivileged. Must sort before 73-seat-late.
      services.udev.packages = [
        (pkgs.writeTextDir "lib/udev/rules.d/70-convertible-uaccess.rules" ''
          SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_SWITCH}=="1", TAG+="uaccess"
          SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_TOUCHSCREEN}=="1", TAG+="uaccess"
        '')
      ];

      systemd.services.tablet-kbd-backlight = {
        description = "Keyboard backlight off in tablet mode";
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          ExecStart = tabletKbdBacklight;
          Restart = "always";
          RestartSec = 2;
        };
      };

      systemd.user.services = {
        auto-rotate = {
          description = "Rotate the built-in panel to follow the accelerometer";
          partOf = [ "umbriel-session.target" ];
          after = [ "umbriel-session.target" ];
          wantedBy = [ "umbriel-session.target" ];
          serviceConfig = {
            ExecStart = lib.getExe autoRotate;
            Restart = "on-failure";
            RestartSec = 2;
          };
        };

        squeekboard = {
          description = "On-screen keyboard (shown on text focus in tablet mode)";
          partOf = [ "umbriel-session.target" ];
          after = [ "umbriel-session.target" ];
          wantedBy = [ "umbriel-session.target" ];
          serviceConfig = {
            ExecStart = lib.getExe pkgs.squeekboard;
            Restart = "on-failure";
            RestartSec = 2;
          };
        };

        tablet-mode = {
          description = "On-screen keyboard and touch gestures only in tablet mode";
          partOf = [ "umbriel-session.target" ];
          after = [ "umbriel-session.target" ];
          wantedBy = [ "umbriel-session.target" ];
          serviceConfig = {
            ExecStart = tabletMode;
            Restart = "always";
            RestartSec = 2;
          };
        };

        # Started and stopped by tablet-mode, so no wantedBy.
        tablet-gestures = {
          description = "Touchscreen gestures (lisgd)";
          partOf = [ "umbriel-session.target" ];
          after = [ "umbriel-session.target" ];
          serviceConfig = {
            ExecStart = lib.getExe tabletGestures;
            Restart = "on-failure";
            RestartSec = 2;
          };
        };
      };
    };
}
