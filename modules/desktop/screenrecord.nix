# Screen recording: `toggle-screenrecord [fullscreen|region]` starts a
# wl-screenrec recording into ~/Videos/Recordings, or stops the running one.
# Screenshots come from noctalia (`noctalia msg screenshot-*`). Binds live in
# dotfiles/config/umbriel/keybinds.toml.
{
  flake.modules.nixos.desktop =
    { lib, pkgs, ... }:
    let
      toggle-screenrecord = pkgs.writeShellScriptBin "toggle-screenrecord" ''
        export PATH=${
          lib.makeBinPath [
            pkgs.wl-screenrec
            pkgs.slurp
            pkgs.libnotify
            pkgs.procps
            pkgs.coreutils
          ]
        }:$PATH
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
                    while kill -0 "$pid" 2>/dev/null; do sleep 0.1; done
                    notify-send -t 3000 "Recording saved" "$VIDEOS_DIR"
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
                wl-screenrec --low-power=off --geometry "$geometry" -f "$output" &
            else
                wl-screenrec --low-power=off -f "$output" &
            fi

            local pid=$!
            echo "$pid" > "$PIDFILE"
            notify-send -t 1500 "Recording started" "$mode"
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
    in
    {
      environment.systemPackages = [ toggle-screenrecord ];
    };
}
