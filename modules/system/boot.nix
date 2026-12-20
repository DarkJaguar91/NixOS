# UEFI boot with systemd-boot, latest kernel by default.
{
  flake.modules.nixos.base =
    { lib, pkgs, ... }:
    {
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;
      boot.loader.grub.enable = false;

      # A host can pin a different kernel by setting this without mkDefault.
      boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
    };
}
