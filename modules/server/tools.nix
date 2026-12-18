# CLI for poking at media and app state by hand: ffprobe for broken files,
# sqlite3/jq for app databases and API replies (Jellyfin, Seerr, HolyArrs).
{
  flake.modules.nixos.server =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        ffmpeg-headless
        jq
        sqlite
        lsof
      ];
    };
}
