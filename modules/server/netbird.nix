# Netbird mesh VPN client (CLI only): remote access to the LAN-only ports,
# alongside the PiKVM routing peer. hosts/DJServer opens service ports on its
# interface.
{
  flake.modules.nixos.server.services.netbird.enable = true;
}
