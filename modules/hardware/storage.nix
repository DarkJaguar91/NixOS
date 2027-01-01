# Aspect: storage — SSD health/maintenance + BTRFS + disk management tools.
{
  flake.modules.nixos.storage =
    { pkgs, ... }:
    {
      services.fstrim.enable = true; # weekly TRIM (discard=async also set on mounts)

      services.btrfs.autoScrub = {
        enable = true;
        interval = "monthly";
        fileSystems = [ "/" ];
      };

      services.smartd = {
        enable = true;
        notifications.wall.enable = true;
      };

      services.udisks2.enable = true; # automount / desktop disk integration

      environment.systemPackages = with pkgs; [
        nvme-cli # `sudo nvme smart-log /dev/nvme0`
        smartmontools # `sudo smartctl -a /dev/nvme0`
        btrfs-progs
        compsize # `sudo compsize /` — real zstd savings
        cryptsetup
        parted
        gptfdisk
        gnome-disk-utility
        dust # du replacement
        duf # df replacement
      ];
    };
}
