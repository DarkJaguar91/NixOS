# Intel graphics.
{
  flake.modules.nixos.gpu-intel =
    { pkgs, ... }:
    {
      boot.initrd.kernelModules = [ "i915" ];

      hardware.graphics.extraPackages = with pkgs; [
        intel-media-driver
        vpl-gpu-rt
      ];
    };
}
