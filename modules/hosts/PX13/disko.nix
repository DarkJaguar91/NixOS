# System disk layout for a reinstall (see modules/base/system/disko.nix).
# Mirrors the current install: 1G ESP, then LUKS2 holding btrfs with the
# top level on / and home + nix subvolumes. disko asks for the LUKS
# passphrase while formatting.
{
  flake.modules.nixos.PX13 =
    let
      btrfsOptions = [
        "compress=zstd"
        "noatime"
      ];
    in
    {
      # false: this disk predates disko, hardware.nix's UUID mounts apply.
      # disko.enableConfig = true;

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
            root = {
              size = "100%";
              content = {
                type = "luks";
                name = "cryptroot";
                # Same as hardware.nix: TRIM through LUKS, skip dm-crypt queues.
                settings = {
                  allowDiscards = true;
                  bypassWorkqueues = true;
                };
                content = {
                  type = "btrfs";
                  extraArgs = [
                    "-L"
                    "root"
                  ];
                  mountpoint = "/";
                  mountOptions = btrfsOptions;
                  subvolumes = {
                    "/home" = {
                      mountpoint = "/home";
                      mountOptions = btrfsOptions;
                    };
                    "/nix" = {
                      mountpoint = "/nix";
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
