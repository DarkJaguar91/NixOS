# Seerr media request manager.
{
  flake.modules.nixos.server = {
    # runs as a DynamicUser with state in /var/lib/seerr — small sqlite db,
    # fine on the root disk (custom dirs fight the sandbox, see prowlarr)
    services.seerr = {
      enable = true;
      openFirewall = false; # 5055, opened on LAN + netbird only (hosts/dj-server.nix)
    };
  };
}
