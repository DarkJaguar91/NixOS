# From nixos-generate-config on this machine. CPU bits live in drivers/amd-cpu.nix.
# Filesystems and LUKS come from disko.nix.
{
  flake.modules.nixos.PX13 =
    { modulesPath, ... }:
    {
      imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

      boot.initrd.availableKernelModules = [
        "nvme"
        "xhci_pci"
        "thunderbolt"
        "usb_storage"
        "sd_mod"
        "sdhci_pci"
      ];

      services.btrfs.autoScrub.enable = true;

      nixpkgs.hostPlatform = "x86_64-linux";
    };
}
