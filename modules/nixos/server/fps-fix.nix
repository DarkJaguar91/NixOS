# fps-fix: repairs a broken frame-rate tag some anime/TV releases ship with.
#
# Some remuxes (ffmpeg Lavf59-era) tag 23.976 fps video as r_frame_rate
# 2997/125 instead of the standard 24000/1001, often with no colour info.
# The NVIDIA Shield (Moonfin/Jellyfin, DirectPlay) judders on these, while the
# same files play fine on the web player. Found on Familiar of Zero
# 2026-12-06; re-tagging fixed it.
#
# The fix is a lossless remux (-c copy): video stamped 24000/1001, and when the
# colour primaries are missing on HD (>=720p) h264/hevc they are tagged BT.709.
# Nothing is re-encoded. Each original is kept in <library>/.fps-fix-originals/
# for 14 days, then pruned.
#
# A timer checks files changed since the last run every 15 minutes, so new
# HolyArrs imports get fixed shortly after they land. `fps-fix all` (as root,
# or `systemctl start fps-fix-all`) sweeps the whole library.
{
  flake.modules.nixos.server =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.local.fpsFix;

      fpsFix = pkgs.writeShellApplication {
        name = "fps-fix";
        runtimeInputs = [
          pkgs.ffmpeg-headless
          pkgs.coreutils
          pkgs.findutils
          pkgs.gawk
        ];
        text = ''
          mode=''${1:-new}   # new = changed since last run; all = everything
          state=/var/lib/fps-fix
          stamp=$state/last-run
          libs=(${lib.escapeShellArgs cfg.libraries})

          next=$(mktemp "$state/next.XXXXXX")   # taken before the scan, so nothing is missed
          newer=()
          if [ "$mode" = new ] && [ -e "$stamp" ]; then
            newer=(-newer "$stamp")
          fi

          probe() { ffprobe -v error -select_streams v:0 -show_entries "stream=$1" -of csv=p=0 "$2" | head -n1; }
          dur() { ffprobe -v error -show_entries format=duration -of csv=p=0 "$1"; }
          nstreams() { ffprobe -v error -show_entries stream=index -of csv=p=0 "$1" | wc -l; }

          fixed=0
          failed=0
          for lib in "''${libs[@]}"; do
            [ -d "$lib" ] || continue
            tmpdir="$lib/.fps-fix-tmp"
            keep="$lib/.fps-fix-originals"

            while IFS= read -r -d "" f; do
              [ "$(probe r_frame_rate "$f")" = "2997/125" ] || continue

              codec=$(probe codec_name "$f")
              prim=$(probe color_primaries "$f")
              height=$(probe height "$f")
              bsf=()
              if { [ -z "$prim" ] || [ "$prim" = unknown ]; } && [ "''${height:-0}" -ge 720 ]; then
                case "$codec" in
                  hevc | h264)
                    bsf=(-bsf:v "''${codec}_metadata=colour_primaries=1:transfer_characteristics=1:matrix_coefficients=1")
                    ;;
                esac
              fi

              mkdir -p "$tmpdir"
              tmp="$tmpdir/$(basename "$f")"
              if ! ffmpeg -nostdin -v error -y -r 24000/1001 -i "$f" -map 0 -c copy "''${bsf[@]}" "$tmp"; then
                echo "FAIL  remux: $f"; rm -f "$tmp"; failed=$((failed + 1)); continue
              fi

              # Same streams, same length, new tag, or the original stays put.
              if [ "$(nstreams "$f")" != "$(nstreams "$tmp")" ] \
                || ! awk -v a="$(dur "$f")" -v b="$(dur "$tmp")" 'BEGIN { d = a - b; exit !(d < 0.5 && d > -0.5) }' \
                || [ "$(probe r_frame_rate "$tmp")" != "24000/1001" ]; then
                echo "FAIL  verify: $f"; rm -f "$tmp"; failed=$((failed + 1)); continue
              fi

              rel=''${f#"$lib"/}
              mkdir -p "$keep/$(dirname "$rel")"
              mv "$f" "$keep/$rel"
              touch "$keep/$rel"   # mv keeps the old mtime; the keepDays prune counts from today
              mv "$tmp" "$f"
              chmod 664 "$f"
              echo "fixed $f (''${codec}, colour: ''${prim:-none}''${bsf:+ -> bt709})"
              fixed=$((fixed + 1))
            done < <(find "$lib" -mindepth 1 -path "$lib/.*" -prune -o -type f -name '*.mkv' "''${newer[@]}" -print0)

            rmdir "$tmpdir" 2>/dev/null || true
            if [ -d "$keep" ]; then
              find "$keep" -type f -mtime +${toString cfg.keepDays} -delete
              find "$keep" -mindepth 1 -type d -empty -delete
            fi
          done

          mv "$next" "$stamp"
          echo "fps-fix ($mode): fixed $fixed, failed $failed"
          [ "$failed" -eq 0 ]
        '';
      };

      serviceConfig = {
        Type = "oneshot";
        User = "holyarrs";
        Group = "media";
        UMask = "0002";
        StateDirectory = "fps-fix";
        Nice = 10;
        IOSchedulingClass = "idle";
      };
    in
    {
      options.local.fpsFix = {
        enable = lib.mkEnableOption "auto-fix of the broken 2997/125 frame-rate tag on new media";

        libraries = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "/media/anime"
            "/media/tv"
            "/media/movies"
          ];
          description = "Library roots to check; each must be writable by the media group.";
        };

        keepDays = lib.mkOption {
          type = lib.types.int;
          default = 14;
          description = "Days to keep each original in <library>/.fps-fix-originals.";
        };
      };

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [ fpsFix ];

        systemd.services.fps-fix = {
          description = "Fix 2997/125 frame-rate tags on newly imported media";
          inherit serviceConfig;
          script = "${lib.getExe fpsFix} new";
        };

        systemd.services.fps-fix-all = {
          description = "Fix 2997/125 frame-rate tags across the whole library";
          inherit serviceConfig;
          script = "${lib.getExe fpsFix} all";
        };

        systemd.timers.fps-fix = {
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnBootSec = "5min";
            OnUnitActiveSec = "15min";
          };
        };
      };
    };
}
