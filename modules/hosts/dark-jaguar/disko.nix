# DarkJaguar system disk layout for a from-scratch install (everything on the
# disk is erased):
#
#   /dev/nvme0n1 (GPT, 1 TB)
#   ├─ ESP   1G    vfat  /boot
#   └─ root  rest  btrfs, zstd + noatime
#        ├─ @root  /
#        ├─ @home  /home
#        ├─ @nix   /nix
#        └─ @log   /var/log
#
# Swap is zram only (system/services.nix).
#
# The 2 TB games/data drive (nvme1n1, btrfs at /storage) is left out on
# purpose so disko can never format it; its mount lives in default.nix.
{
  flake.modules.nixos.dark-jaguar =
    let
      btrfsOptions = [
        "compress=zstd"
        "noatime"
      ];
    in
    {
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

            root = {
              size = "100%";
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
}
