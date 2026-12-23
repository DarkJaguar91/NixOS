# System disk layout (see modules/base/system/disko.nix). disko formatted
# this disk, so it also owns the mounts (by partition label):
#
#   ESP   1G    vfat  /boot
#   luks  rest  LUKS2 "cryptroot" (passphrase asked at format and at boot)
#     └─ btrfs, zstd + noatime
#          ├─ @root  /
#          ├─ @home  /home
#          ├─ @nix   /nix
#          └─ @log   /var/log
#
# Swap is zram only (base/system/zram.nix).
{
  flake.modules.nixos.PX13 =
    let
      btrfsOptions = [
        "compress=zstd"
        "noatime"
      ];
    in
    {
      disko.enableConfig = true;

      disko.devices.disk.main = {
        type = "disk";
        device = "/dev/disk/by-id/nvme-Sandisk_PC_SN5100S_SDFQTSM-1T00-1002_25483S804610";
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
            luks = {
              size = "100%";
              content = {
                type = "luks";
                name = "cryptroot";
                # Pass TRIM through LUKS so the weekly fstrim reaches the SSD (it
                # reveals which blocks are free, not their contents).
                # bypassWorkqueues skips dm-crypt's extra queueing, faster on NVMe.
                settings = {
                  allowDiscards = true;
                  bypassWorkqueues = true;
                };
                content = {
                  type = "btrfs";
                  extraArgs = [ "-f" ];
                  # zstd: btrfs samples each file first and stores already-compressed
                  # data (most game assets) as-is; only new writes get compressed.
                  # noatime: reading a file doesn't write its access time back.
                  subvolumes = {
                    "@root" = {
                      mountpoint = "/";
                      mountOptions = btrfsOptions;
                    };
                    "@home" = {
                      mountpoint = "/home";
                      mountOptions = btrfsOptions;
                    };
                    "@nix" = {
                      mountpoint = "/nix";
                      mountOptions = btrfsOptions;
                    };
                    "@log" = {
                      mountpoint = "/var/log";
                      mountOptions = btrfsOptions;
                    };
                  };
                };
              };
            };
          };
        };
      };
    };
}
