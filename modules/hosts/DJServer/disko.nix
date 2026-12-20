# System disk layout for a reinstall (see modules/base/system/disko.nix).
# Mirrors the current install on the Kingston NVMe: 1G ESP, 16G swap, btrfs
# with the top level on / and home + nix subvolumes. The ZFS pools (fast,
# media) live on other disks and are not listed here, so disko never
# touches them; they're imported by hardware.nix as before.
{
  flake.modules.nixos.DJServer = {
    # false: this disk predates disko, hardware.nix's UUID mounts apply.
    # disko.enableConfig = true;

    disko.devices.disk.main = {
      type = "disk";
      device = "/dev/disk/by-id/nvme-KINGSTON_OM8PGP41024Q-A0_50026B7382FA98F2";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [
                "fmask=0077"
                "dmask=0077"
              ];
            };
          };
          swap = {
            size = "16G";
            content.type = "swap";
          };
          root = {
            size = "100%";
            content = {
              type = "btrfs";
              extraArgs = [
                "-L"
                "root"
              ];
              mountpoint = "/";
              subvolumes = {
                "/home".mountpoint = "/home";
                "/nix".mountpoint = "/nix";
              };
            };
          };
        };
      };
    };
  };
}
