# Public sites: Caddy reverse proxy with Let's Encrypt, and Namecheap
# dynamic DNS for each vhost. Everything else stays LAN/netbird-only.
# Needs 80+443 forwarded to this host (80 for the ACME HTTP-01 challenge).
#
# A new public site only needs a vhost here; ddclient picks up its record.
# One-time DDNS setup: Namecheap > Domain > Advanced DNS > Dynamic DNS on;
# its password goes in /fast/appdata/ddclient/namecheap-password (root, 0600).
{ config, ... }:
let
  zone = "brandontalbot.com";
in
{
  flake.modules.nixos.server =
    { lib, ... }:
    let
      vhosts = {
        ${zone} = 8096; # jellyfin
        "seerr.${zone}" = 5055;
        "immich.${zone}" = 2283;
      };
    in
    {
      services.caddy = {
        enable = true;
        email = config.meta.owner.email; # Let's Encrypt expiry notices
        virtualHosts = lib.mapAttrs (_: port: {
          extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
        }) vhosts;
      };
      networking.firewall.allowedTCPPorts = [
        80
        443
      ];

      services.ddclient = {
        enable = true;
        protocol = "namecheap";
        server = "dynamicdns.park-your-domain.com";
        username = zone; # Namecheap's login is the domain itself
        passwordFile = "/fast/appdata/ddclient/namecheap-password";
        # "brandontalbot.com" -> "@", "seerr.brandontalbot.com" -> "seerr"
        domains = map (h: if h == zone then "@" else lib.removeSuffix ".${zone}" h) (lib.attrNames vhosts);
        usev4 = "webv4, webv4=ipify-ipv4";
        usev6 = ""; # IPv4-only connection
        interval = "5min";
      };
    };
}
