# AMD graphics. Hybrid hosts can import more than one gpu-* aspect.
{
  flake.modules.nixos.gpu-amd = {
    # Mesa and RADV are supplied by hardware.graphics. Loading amdgpu in the
    # initrd gives Wayland early KMS without replacing NixOS's normal driver
    # selection.
    boot.initrd.kernelModules = [ "amdgpu" ];
  };
}
