# px13 disk layout: GPT -> 1G ESP + LUKS2 -> BTRFS subvolumes. No disk swap (zram only).
# The passphrase file is read ONLY at format time by disko; it is never
# referenced at boot (you type the passphrase in the systemd initrd).
{ inputs, ... }:
{
  flake.modules.nixos.host-px13 = {
    imports = [ inputs.disko.nixosModules.disko ];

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
              mountOptions = [ "umask=0077" ];
            };
          };
          luks = {
            size = "100%";
            content = {
              type = "luks";
              name = "cryptroot";
              passwordFile = "/tmp/secret.key";
              settings = {
                allowDiscards = true; # TRIM through dm-crypt
                bypassWorkqueues = true; # lower latency on NVMe
              };
              extraFormatArgs = [ "--type luks2" ];
              content = {
                type = "btrfs";
                extraArgs = [
                  "-f"
                  "-L"
                  "nixos"
                ];
                subvolumes =
                  let
                    opts = [
                      "compress=zstd:1"
                      "noatime"
                      "discard=async"
                    ];
                  in
                  {
                    "@root" = {
                      mountpoint = "/";
                      mountOptions = opts;
                    };
                    "@home" = {
                      mountpoint = "/home";
                      mountOptions = opts;
                    };
                    "@nix" = {
                      mountpoint = "/nix";
                      mountOptions = opts;
                    };
                    "@log" = {
                      mountpoint = "/var/log";
                      mountOptions = opts;
                    };
                    "@snapshots" = {
                      mountpoint = "/.snapshots";
                      mountOptions = opts;
                    };
                  };
              };
            };
          };
        };
      };
    };

    fileSystems."/var/log".neededForBoot = true;
  };
}
