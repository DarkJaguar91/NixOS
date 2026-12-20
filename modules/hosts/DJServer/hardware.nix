# From nixos-generate-config on this machine, plus the ZFS data pools.
# The UUID mounts apply until disko owns the system disk (disko.nix,
# disko.enableConfig); the ZFS pools are always mounted from here.
{
  flake.modules.nixos.DJServer =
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
        "xhci_pci"
        "thunderbolt"
        "nvme"
        "ahci"
        "usb_storage"
        "usbhid"
        "sd_mod"
        "sr_mod"
      ];
      boot.kernelModules = [ "kvm-intel" ];
      hardware.cpu.intel.updateMicrocode = true;

      fileSystems."/" = lib.mkIf uuidMounts {
        device = "/dev/disk/by-uuid/12a9371e-547e-4a2a-b48c-ac651ad36fc3";
        fsType = "btrfs";
      };
      fileSystems."/nix" = lib.mkIf uuidMounts {
        device = "/dev/disk/by-uuid/12a9371e-547e-4a2a-b48c-ac651ad36fc3";
        fsType = "btrfs";
        options = [ "subvol=nix" ];
      };
      fileSystems."/home" = lib.mkIf uuidMounts {
        device = "/dev/disk/by-uuid/12a9371e-547e-4a2a-b48c-ac651ad36fc3";
        fsType = "btrfs";
        options = [ "subvol=home" ];
      };
      fileSystems."/boot" = lib.mkIf uuidMounts {
        device = "/dev/disk/by-uuid/4022-9A02";
        fsType = "vfat";
        options = [
          "fmask=0077"
          "dmask=0077"
        ];
      };
      swapDevices = lib.mkIf uuidMounts [ { device = "/dev/disk/by-uuid/f35f5159-7056-4c66-9b47-d979003e9f19"; } ];

      # ZFS data pools: fast (appdata, immich postgres) and media (library,
      # downloads, photos).
      networking.hostId = "b13430a2"; # required by ZFS
      boot.supportedFilesystems = [ "zfs" ];
      boot.zfs.forceImportRoot = false;
      boot.zfs.extraPools = [
        "fast"
        "media"
      ];
      # Cap the ARC at 24 GiB (default is ~all RAM); it shrinks slowly under
      # pressure, so services would otherwise fight it for memory.
      boot.kernelParams = [ "zfs.zfs_arc_max=${toString (24 * 1024 * 1024 * 1024)}" ];
      services.zfs = {
        autoScrub.enable = true;
        trim.enable = true;
      };

      # immich's postgres on the fast pool (dataset has mountpoint=legacy)
      fileSystems."/var/lib/postgresql" = {
        device = "fast/immich-pg";
        fsType = "zfs";
      };

      nixpkgs.hostPlatform = "x86_64-linux";
    };
}
