# Seerr request manager, public at seerr.brandontalbot.com (caddy.nix).
# DynamicUser; small sqlite state in /var/lib/seerr.
{
  flake.modules.nixos.server.services.seerr = {
    enable = true;
    openFirewall = false; # 5055, LAN + netbird only (hosts/DJServer)
  };
}
