# Games. Graphical, so leave this out on headless hosts.
{
  flake.modules.nixos.gaming =
    { pkgs, ... }:
    {
      # The module (rather than a bare package) sets up the 32-bit libraries,
      # udev rules for controllers, and the Steam runtime.
      programs.steam.enable = true;

      environment.systemPackages = with pkgs; [
        protonplus # Proton / Wine compatibility tool manager
      ];
    };
}
