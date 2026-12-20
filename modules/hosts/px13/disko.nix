# PX13 disk layout for a from-scratch install (everything on the disk is erased):
#
#   /dev/nvme0n1 (GPT)
#   ├─ ESP   1G  vfat  /boot
#   └─ luks  rest LUKS2 "cryptroot" (passphrase asked at format and at boot)
#        └─ btrfs, zstd + noatime
#             ├─ @root  /
#             ├─ @home  /home
#             ├─ @nix   /nix
#             └─ @log   /var/log
#
# Swap is zram only (system/services.nix).
{
  flake.modules.nixos.px13 =
    let
      btrfsOptions = [
        "compress=zstd"
        "noatime"
      ];
    in
    {
      # The running install predates disko (plain btrfs on partitions labelled
      # ESP/primary), so its mounts still come from _hardware-configuration.nix.
      # When reinstalling with disko: delete this line and regenerate the
      # hardware config with --no-filesystems (see README.md).
      disko.enableConfig = false;

      disko.devices.disk.main = {
        type = "disk";
        device = "/dev/nvme0n1";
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
                mountOptions = [ "umask=0077" ];
              };
            };

            luks = {
              size = "100%";
              content = {
                type = "luks";
                name = "cryptroot";
                settings.allowDiscards = true;
                content = {
                  type = "btrfs";
                  extraArgs = [ "-f" ];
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
