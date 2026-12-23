# From nixos-generate-config on this machine. CPU bits live in drivers/amd-cpu.nix.
# The system disk comes from disko.nix; /storage is mounted from here.
{
  flake.modules.nixos.DarkJaguar =
    { modulesPath, ... }:
    {
      imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

      boot.initrd.availableKernelModules = [
        "nvme"
        "xhci_pci_prom21"
        "xhci_pci"
        "ahci"
        "usb_storage"
        "usbhid"
        "sd_mod"
      ];

      # 2 TB NVMe for games and bulk data. nofail: still boot if it dies.
      fileSystems."/storage" = {
        device = "/dev/disk/by-uuid/c6ad7265-5c71-4fe1-85a9-4e5e77282909";
        fsType = "btrfs";
        options = [
          "compress=zstd"
          "noatime"
          "nofail"
        ];
      };

      services.btrfs.autoScrub.enable = true;

      nixpkgs.hostPlatform = "x86_64-linux";
    };
}
