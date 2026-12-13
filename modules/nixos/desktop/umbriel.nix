{ inputs, ... }:
{
  flake.modules.nixos.desktop =
    { pkgs, lib, ... }:
    let
      toggle-screenrecord = pkgs.writeShellScriptBin "toggle-screenrecord" ''
        PIDFILE="''${XDG_RUNTIME_DIR:-/tmp}/umbriel-screenrecord.pid"
        MODE="''${1:-fullscreen}"
        VIDEOS_DIR="$HOME/Videos/Recordings"
        mkdir -p "$VIDEOS_DIR"

        stop_recording() {
            if [[ -f "$PIDFILE" ]]; then
                local pid
                pid="$(cat "$PIDFILE")"
                rm -f "$PIDFILE"
                if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
                    kill -INT "$pid" 2>/dev/null || true
                    wait "$pid" 2>/dev/null || true
                    return 0
                fi
            fi
            pkill -INT -x wl-screenrec 2>/dev/null || true
        }

        start_recording() {
            local mode="$1"
            local timestamp output geometry

            timestamp="$(date +%Y%m%d_%H%M%S)"
            output="''${VIDEOS_DIR}/recording_''${mode}_''${timestamp}.mp4"

            if [[ "$mode" == "region" ]]; then
                if ! geometry="$(slurp 2>/dev/null)" || [[ -z "$geometry" ]]; then
                    echo "Area selection cancelled" >&2
                    exit 0
                fi
                wl-screenrec --geometry "$geometry" -f "$output" &
            else
                wl-screenrec -f "$output" &
            fi

            local pid=$!
            echo "$pid" > "$PIDFILE"
        }

        if [[ -f "$PIDFILE" ]]; then
            pid="$(cat "$PIDFILE")"
            if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
                stop_recording
                exit 0
            else
                rm -f "$PIDFILE"
            fi
        fi

        if pgrep -x wl-screenrec >/dev/null 2>&1; then
            stop_recording
            exit 0
        fi

        start_recording "$MODE"
      '';

      # Steam launch wrapper: `umbriel-game <launch opts> %command%`.
      # On umbriel, turn on MangoHud (configured with MangoJuice); Gaming Mode
      # has Steam's own performance overlay. Games stay on X11 by default:
      # Steam picks the Steam Input layout from the focused X11 window, so a
      # native Wayland game window makes it fall back to the Desktop layout.
      # UMBRIEL_GAME_WAYLAND=1 opts into Proton's Wayland driver anyway.
      # Gaming Mode is already inside gamescope, so pass straight through.
      umbriel-game = pkgs.writeShellScriptBin "umbriel-game" ''
        if [[ -z "''${GAMESCOPE_WAYLAND_DISPLAY:-}" && "''${XDG_CURRENT_DESKTOP:-}" != gamescope ]]; then
            export MANGOHUD=1
            if [[ "''${UMBRIEL_GAME_WAYLAND:-0}" == 1 ]]; then
                export PROTON_ENABLE_WAYLAND=1
            fi
        fi
        exec "$@"
      '';
    in
    {
      imports = [
        inputs.umbriel.nixosModules.default
      ];

      # Enable Umbriel Wayland compositor
      programs.umbriel.enable = true;

      # Upstream only forwards touchscreen input as wl_touch, so fingers do
      # nothing in clients that never bind it (kitty, ...); the patch falls
      # back to pointer emulation there, like the stylus path already does.
      # Drop it once upstream's src/input/cursor_touch.cpp handles this.
      programs.umbriel.package =
        inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
          (old: {
            patches = (old.patches or [ ]) ++ [ ../../../patches/umbriel-touch-pointer-emulation.patch ];
          });

      dots.directories.".config/umbriel" = "umbriel";

      environment.systemPackages = with pkgs; [
        wl-screenrec
        toggle-screenrecord
        umbriel-game
      ];
    };
}
