# Plain Steam, plus ProtonPlus to install Proton-GE & co. and MangoHud for an
# FPS/temps overlay (per game: launch options `mangohud %command%`).
{
  flake.modules.nixos.gaming =
    { pkgs, ... }:
    {
      programs.steam.enable = true;

      environment.systemPackages = with pkgs; [
        protonplus
        mangohud
      ];

      # Steam expects ~/.steam/steam and ~/.steam/root to be links to its data
      # dir. If anything writes into ~/.steam/steam first (noctalia's Steam
      # theme does), it becomes a real directory and Steam's bootstrap fails.
      # Create the links at login; `L` never replaces an existing path.
      systemd.user.tmpfiles.rules = [
        "d %h/.local/share/Steam 0700 - - -"
        "d %h/.steam 0755 - - -"
        "L %h/.steam/steam - - - - %h/.local/share/Steam"
        "L %h/.steam/root - - - - %h/.local/share/Steam"
      ];
    };
}
