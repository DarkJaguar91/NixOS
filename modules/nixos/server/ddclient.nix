# Dynamic DNS: keeps brandontalbot.com's records at Namecheap pointed at the
# current public IP. The host list comes from Caddy's virtual hosts, so a new
# public site only needs a vhost in caddy.nix: its A record follows.
#
# One-time setup: Namecheap > Domain > Advanced DNS > Dynamic DNS on; its
# password goes in /fast/appdata/ddclient/namecheap-password (root, 0600).
{
  flake.modules.nixos.server =
    { config, lib, ... }:
    let
      zone = "brandontalbot.com";
      # "brandontalbot.com" -> "@", "seerr.brandontalbot.com" -> "seerr"
      hosts = lib.pipe (lib.attrNames config.services.caddy.virtualHosts) [
        (lib.filter (h: h == zone || lib.hasSuffix ".${zone}" h))
        (map (h: if h == zone then "@" else lib.removeSuffix ".${zone}" h))
      ];
    in
    {
      services.ddclient = {
        enable = true;
        protocol = "namecheap";
        server = "dynamicdns.park-your-domain.com";
        username = zone; # Namecheap's login is the domain itself
        passwordFile = "/fast/appdata/ddclient/namecheap-password";
        domains = hosts;
        usev4 = "webv4, webv4=ipify-ipv4";
        usev6 = ""; # no IPv6 records; the connection is IPv4-only
        interval = "5min";
      };
    };
}
