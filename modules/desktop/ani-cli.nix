# ani-cli: anime streaming in mpv.
#
# Patched: the ZokoAnime HLS master playlist keeps audio in separate
# EXT-X-MEDIA renditions, but ani-cli 5.1 hands mpv a single quality
# variant, which is video only, so playback has no sound. With the patch,
# "best" (the default) passes the master playlist instead: mpv then picks the
# best video plus the default audio track, and other languages can be picked
# with `#`. Explicit qualities (-q 720 etc.) still get the silent variant.
# Drop this once upstream fixes it.
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        (pkgs.ani-cli.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace ani-cli \
              --replace-fail \
                'best) _result=$(printf "%s" "$links" | head -n 1) ;;' \
                'best) _result="best >$_m3u8_master" ;;'
          '';
        }))
      ];
    };
}
