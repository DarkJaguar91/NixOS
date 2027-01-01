# Aspect: gaming — Steam, GameMode, MangoHud and ProtonPlus.
#
# To use GameMode and MangoHud in a game, set its launch options in Steam to:
#   gamemoderun mangohud %command%
# MangoHud's look is in chezmoi (~/.config/MangoHud).
{
  flake.modules.nixos.gaming =
    { pkgs, ... }:
    {
      # Also sets up 32-bit graphics and access to Steam controllers.
      programs.steam.enable = true;

      # Raises CPU performance while a game runs. Only members of the gamemode
      # group may change the CPU settings.
      programs.gamemode.enable = true;
      users.users.brandon.extraGroups = [ "gamemode" ];

      environment.systemPackages = with pkgs; [
        mangohud # performance overlay, Right Shift + F12 to toggle
        protonplus # installs Proton-GE and other compatibility tools
      ];
    };
}
