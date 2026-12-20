# From nixos-generate-config on this machine. CPU bits live in drivers/amd-cpu.nix.
# The UUID mounts apply until disko owns the disk (disko.nix, disko.enableConfig).
{
  flake.modules.nixos.PX13 =
    {
      config,
      lib,
      modulesPath,
      ...
    }:
    let
      uuidMounts = !config.disko.enableConfig;
      root = "/dev/mapper/luks-ba6c0aaf-a132-4761-9e43-1dd0f79c6e51";
      btrfsOptions = [
        "compress=zstd"
        "noatime"
      ];
    in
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

      boot.initrd.luks.devices."luks-ba6c0aaf-a132-4761-9e43-1dd0f79c6e51" = lib.mkIf uuidMounts {
        device = "/dev/disk/by-uuid/ba6c0aaf-a132-4761-9e43-1dd0f79c6e51";
        # Pass TRIM through LUKS so the weekly fstrim reaches the SSD (it
        # reveals which blocks are free, not their contents). bypassWorkqueues
        # skips dm-crypt's extra queueing, faster on NVMe.
        allowDiscards = true;
        bypassWorkqueues = true;
      };

      # zstd: btrfs samples each file first and stores already-compressed
      # data (most game assets) as-is; only new writes get compressed.
      # noatime: reading a file doesn't write its access time back.
      fileSystems."/" = lib.mkIf uuidMounts {
        device = root;
        fsType = "btrfs";
        options = btrfsOptions;
      };
      fileSystems."/home" = lib.mkIf uuidMounts {
        device = root;
        fsType = "btrfs";
        options = [ "subvol=home" ] ++ btrfsOptions;
      };
      fileSystems."/nix" = lib.mkIf uuidMounts {
        device = root;
        fsType = "btrfs";
        options = [ "subvol=nix" ] ++ btrfsOptions;
      };
      fileSystems."/boot" = lib.mkIf uuidMounts {
        device = "/dev/disk/by-uuid/AF0C-6575";
        fsType = "vfat";
        options = [
          "fmask=0077"
          "dmask=0077"
        ];
      };

      services.btrfs.autoScrub.enable = true;

      nixpkgs.hostPlatform = "x86_64-linux";
    };
}
