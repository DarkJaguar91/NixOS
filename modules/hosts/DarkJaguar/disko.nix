# System disk layout for a reinstall (see modules/base/system/disko.nix).
# Mirrors the current install: ESP, swap partition, ext4 root. /storage
# (btrfs data disk) is not listed here, so disko never touches it; it's
# mounted by hardware.nix as before.
#
# TODO: not yet filled in from the machine. Run on DarkJaguar:
#   lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS; ls -l /dev/disk/by-id/ | grep -v part
# then set `device` and the ESP/swap sizes below. Until then the device path
# doesn't exist, so the disko script fails before wiping anything.
{
  flake.modules.nixos.DarkJaguar = {
    # false: this disk predates disko, hardware.nix's UUID mounts apply.
    # disko.enableConfig = true;

    disko.devices.disk.main = {
      type = "disk";
      device = "/dev/disk/by-id/TODO-set-from-DarkJaguar";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "1G"; # TODO: check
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
            size = "16G"; # TODO: check
            content.type = "swap";
          };
          root = {
            size = "100%";
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/";
            };
          };
        };
      };
    };
  };
}
