# System disk layout (see modules/base/system/disko.nix). disko formatted
# this disk, so it also owns the mounts (by partition label):
#
#   ESP   1G    vfat  /boot
#   root  rest  btrfs, zstd + noatime
#     ├─ @root  /
#     ├─ @home  /home
#     ├─ @nix   /nix
#     └─ @log   /var/log
#
# Swap is zram only (base/system/zram.nix). /storage (btrfs data disk) is not
# listed here, so disko never touches it; it's mounted by hardware.nix.
{
  flake.modules.nixos.DarkJaguar =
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
                mountOptions = [
                  "fmask=0077"
                  "dmask=0077"
                ];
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
