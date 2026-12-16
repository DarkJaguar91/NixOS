# Disk health: smartd watches SMART/NVMe health. Every host gets wall
# messages; desktops also get a desktop notification (systembus-notify),
# since wall only reaches open terminals.
# Manual look: `smartctl -a /dev/nvme0` or `nvme smart-log /dev/nvme0`.
# TRIM runs weekly via fstrim.
{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      services.smartd = {
        enable = true;
        notifications.wall.enable = true;
      };
      services.fstrim.enable = true;

      environment.systemPackages = with pkgs; [
        smartmontools
        nvme-cli
      ];
    };

  # Single-user machines: any local user could spam these notifications.
  flake.modules.nixos.desktop.services.smartd.notifications.systembus-notify.enable = true;
}
