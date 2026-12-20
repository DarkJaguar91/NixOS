# Disk health, filesystem checks, firmware updates and log size, for every host.
{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      # Watch every disk's SMART/NVMe health (wear, spare, media errors,
      # temperature) and warn when it degrades. `smartctl -a /dev/nvme0n1`
      # shows the current state.
      services.smartd.enable = true;
      environment.systemPackages = [ pkgs.smartmontools ];

      # Read every block monthly and check it against btrfs checksums. Each
      # filesystem is scrubbed once, however many subvolumes are mounted.
      services.btrfs.autoScrub = {
        enable = true;
        interval = "monthly";
      };

      # Firmware updates from LVFS (BIOS, NVMe, Wi-Fi, ...): `fwupdmgr update`.
      services.fwupd.enable = true;

      # Keep the journal from slowly filling the disk.
      services.journald.settings.Journal.SystemMaxUse = "1G";
    };

  # Show smartd's warnings as desktop notifications (headless hosts still get
  # them on every terminal via wall).
  flake.modules.nixos.gui = {
    services.smartd.notifications.systembus-notify.enable = true;
  };
}
