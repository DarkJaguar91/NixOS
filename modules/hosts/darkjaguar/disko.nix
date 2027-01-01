# darkjaguar disk layout: GPT -> 1G ESP + LUKS2 -> BTRFS subvolumes. No disk swap (zram only).
# Only the 1 TB system NVMe; the 2 TB storage disk is mounted in default.nix.
# The passphrase file is read ONLY at format time by disko; it is never
# referenced at boot (you type the passphrase in the systemd initrd).
{ inputs, ... }:
{
  flake.modules.nixos.host-darkjaguar = {
    imports = [ inputs.disko.nixosModules.disko ];

    disko.devices.disk.main = {
      type = "disk";
      device = "/dev/disk/by-id/nvme-NVMe_CA6-8D1024_0023065003F2";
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
