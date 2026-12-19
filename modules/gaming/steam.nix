# Plain Steam, plus ProtonPlus to install Proton-GE & co. and MangoHud for an
# FPS/temps overlay (per game: launch options `mangohud %command%`).
# GameMode raises CPU/GPU performance while a game runs (per game: launch
# options `gamemoderun %command%`, combine as `gamemoderun mangohud %command%`).
{ config, ... }:
{
  flake.modules.nixos.gaming =
    { pkgs, ... }:
    {
      programs.steam.enable = true;
      programs.gamemode.enable = true;
      # the group may switch the CPU governor / GPU clocks without a prompt
      users.users.${config.meta.owner.username}.extraGroups = [ "gamemode" ];

      environment.systemPackages = with pkgs; [
        protonplus
        mangohud
      ];
      dots.links.".config/MangoHud" = "config/MangoHud";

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
