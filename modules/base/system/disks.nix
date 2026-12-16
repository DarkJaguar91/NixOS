# Disk health: smartd watches SMART/NVMe health and warns logged-in users
# (wall) on failures. `smartctl -a /dev/nvme0` / `nvme smart-log /dev/nvme0`
# for a manual look. TRIM runs weekly via fstrim (NixOS default).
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
}
