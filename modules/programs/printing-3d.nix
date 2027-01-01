# Aspect: printing-3d — 3D printing tools.
{
  flake.modules.nixos.printing-3d =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        orca-slicer
      ];
    };
}
