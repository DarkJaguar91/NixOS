# Games. Graphical, so leave this out on headless hosts.
{
  flake.modules.nixos.gaming =
    { pkgs, ... }:
    {
      # The module (rather than a bare package) sets up the 32-bit libraries,
      # udev rules for controllers, and the Steam runtime.
      programs.steam.enable = true;

      # GameMode's daemon and rights to renice games and switch CPU governors.
      # Run a game with `gamemoderun %command%` in its Steam launch options.
      programs.gamemode.enable = true;

      environment.systemPackages = with pkgs; [
        protonplus # Proton / Wine compatibility tool manager
      ];
    };
}
