# 3D printing: slicer software. Add to a host with the `printing3d` module.
{
  flake.modules.nixos.printing3d =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        orca-slicer
      ];
    };
}
