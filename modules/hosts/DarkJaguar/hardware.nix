# From nixos-generate-config on this machine. CPU bits live in drivers/amd-cpu.nix.
# The UUID mounts apply until disko owns the system disk (disko.nix,
# disko.enableConfig); /storage is always mounted from here.
{
  flake.modules.nixos.DarkJaguar =
    {
      config,
      lib,
      modulesPath,
      ...
    }:
    let
      uuidMounts = !config.disko.enableConfig;
    in
    {
      imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

      boot.initrd.availableKernelModules = [
        "nvme"
        "xhci_pci"
        "ahci"
        "usb_storage"
        "usbhid"
        "sd_mod"
      ];

      fileSystems."/" = lib.mkIf uuidMounts {
        device = "/dev/disk/by-uuid/bf057802-9996-4085-8c04-7a931eb05f41";
        fsType = "ext4";
      };
      fileSystems."/boot" = lib.mkIf uuidMounts {
        device = "/dev/disk/by-uuid/43C0-4920";
        fsType = "vfat";
        options = [
          "fmask=0077"
          "dmask=0077"
        ];
      };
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
      swapDevices = lib.mkIf uuidMounts [ { device = "/dev/disk/by-uuid/7863607d-0809-4418-bbe6-6f229ec1e7c0"; } ];

      services.btrfs.autoScrub = {
        enable = true;
        fileSystems = [ "/storage" ];
      };

      nixpkgs.hostPlatform = "x86_64-linux";
    };
}
