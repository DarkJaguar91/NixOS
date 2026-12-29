# yorha-shot: region screenshots and recordings with an animated selector (Quickshell), in the
# noctalia shell's colours. Bound in dotfiles/config/umbriel-shell/noctalia.toml.
# Source: dotfiles/config/quickshell/yorha-shot.
{
  flake.modules.nixos.desktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.desktop.shells.noctalia.enable {
        environment.systemPackages = [
          (pkgs.writeShellApplication {
            name = "yorha-shot";
            runtimeInputs = with pkgs; [
              quickshell
              grim
              imagemagick
              wl-clipboard
              libnotify
              gawk
              wl-screenrec
              pulseaudio # pactl
            ];
            text = ''
              # usage: yorha-shot [video|screen|stop]   (see the README next to shell.qml)
              pidfile="''${XDG_RUNTIME_DIR:?}/yorha-record.pid"

              # umbriel comes from the session's PATH; without an answer from it
              # the first monitor is used.
              focused() {
                umbriel outputs 2>/dev/null | awk '/^[^ ]/ { o = $1 } /^ +Focused: yes/ { print o; exit }' || true
              }

              # Stops the running recording; false if there is none.
              stop() {
                local pid
                read -r pid 2>/dev/null < "$pidfile" || return 1
                [ "$(cat "/proc/$pid/comm" 2>/dev/null)" = wl-screenrec ] || return 1
                kill -INT "$pid"
              }

              # Refreshes the bar's recording timer (dotfiles/noctalia/plugins/yorha-rec).
              pill() {
                noctalia msg plugin brandon/yorha-rec:timer all refresh >/dev/null 2>&1 || true
              }

              # record <-g "x,y WxH" | -o output>
              record() {
                local dir file sink pid
                dir="$HOME/Videos/Recordings"
                mkdir -p "$dir"
                file="$dir/$(date +%Y-%m-%d_%H-%M-%S).mp4"
                sink=$(pactl get-default-sink 2>/dev/null) || sink=
                wl-screenrec "$1" "$2" ''${sink:+--audio --audio-device "$sink.monitor"} -f "$file" &
                pid=$!
                printf '%s\n%s\n' "$pid" "$(date +%s)" > "$pidfile"
                pill
                wait "$pid" || true
                rm -f "$pidfile"
                pill
                if [ -s "$file" ]; then
                  printf 'file://%s\r\n' "$file" | wl-copy --type text/uri-list
                  notify-send -a ss "Recording saved and copied" "$file"
                else
                  rm -f "$file"
                  notify-send -a ss "Recording failed"
                fi
              }

              case "''${1:-}" in
                record) shift; record "$@" ;;
                stop) stop || true ;;
                screen) stop || record -o "$(focused)" ;;
                video | "")
                  if [ "''${1:-}" = video ]; then
                    ! stop || exit 0
                    export YORHA_MODE=video
                  fi
                  YORHA_SELF=$0
                  YORHA_OUTPUT=$(focused)
                  export YORHA_SELF YORHA_OUTPUT
                  exec quickshell --no-duplicate -c yorha-shot
                  ;;
                *) echo "usage: yorha-shot [video|screen|stop]" >&2; exit 2 ;;
              esac
            '';
          })
        ];

        dots.links.".config/quickshell/yorha-shot" = "config/quickshell/yorha-shot";
        # Recording timer for the bar
        dots.links.".local/share/noctalia/plugins/yorha-rec" = "noctalia/plugins/yorha-rec";
        dots.links.".config/noctalia/yorha-shot.toml" = "noctalia/yorha-shot.toml";
      };
    };
}
