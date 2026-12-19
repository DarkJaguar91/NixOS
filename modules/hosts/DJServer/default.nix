# Headless media server: Intel i5-1235U (2P+8E, 10C/12T), RTX 2000 Ada,
# btrfs root + ZFS data pools (fast, media).
{ inputs, config, ... }:
{
  flake.nixosConfigurations.DJServer = inputs.nixpkgs.lib.nixosSystem {
    modules = with config.flake.modules.nixos; [
      DJServer
      base
      server
      nvidia
    ];
  };

  flake.modules.nixos.DJServer =
    { config, ... }:
    {
      networking.hostName = "DJServer";

      boot.loader.systemd-boot.enable = true;
      boot.loader.systemd-boot.configurationLimit = 10;
      boot.loader.efi.canTouchEfiVariables = true;
      # Default kernel on purpose: ZFS supports it, _latest it may not.

      # Base leaves NetworkManager to desktops; here it owns the bond below.
      networking.networkmanager.enable = true;

      # Both ethernet ports bonded into one logical interface. active-backup:
      # all traffic on port1, port2 takes over only if port1 loses link.
      # balance-alb stalled streams to clients on the TP-Link Deco mesh (it
      # answers from two MACs for one IP); Deco has no LACP for 802.3ad.
      networking.networkmanager.ensureProfiles.profiles = {
        bond0 = {
          connection = {
            id = "bond0";
            type = "bond";
            interface-name = "bond0";
          };
          bond = {
            mode = "active-backup";
            primary = "enp94s0";
            miimon = "100";
          };
          # Pin the bond to port1's permanent MAC; otherwise the kernel makes
          # up a random locally-administered one on every boot.
          ethernet.cloned-mac-address = "00:E0:4C:0F:31:D6";
          ipv4 = {
            method = "manual";
            addresses = "192.168.68.254/24";
            gateway = "192.168.68.1";
            # keyfile format: semicolon-separated, unlike nmcli's commas
            dns = "1.1.1.1;8.8.8.8;";
            ignore-auto-dns = true;
          };
        };
        bond0-port1.connection = {
          id = "bond0-port1";
          type = "ethernet";
          interface-name = "enp94s0";
          master = "bond0";
          slave-type = "bond";
        };
        bond0-port2.connection = {
          id = "bond0-port2";
          type = "ethernet";
          interface-name = "enp95s0";
          master = "bond0";
          slave-type = "bond";
        };
      };

      services.openssh = {
        enable = true;
        openFirewall = false; # LAN + netbird only, below
      };

      # Service ports are reachable only from the LAN (bond0) and the netbird
      # mesh; every server module keeps openFirewall = false and is listed
      # here instead. Open on all interfaces: 80/443 (server/caddy.nix) and
      # netbird's own WireGuard port.
      networking.firewall.interfaces =
        let
          tcp = config.services.openssh.ports ++ [
            2283 # immich
            5055 # seerr
            6262 # holyarrs
            8080 # sabnzbd
            8096 # jellyfin http
            8920 # jellyfin https
            9696 # prowlarr
          ];
        in
        {
          bond0 = {
            allowedTCPPorts = tcp;
            # discovery broadcasts only make sense on the LAN
            allowedUDPPorts = [
              1900 # ssdp (jellyfin dlna)
              7359 # jellyfin client discovery
            ];
          };
          ${config.services.netbird.clients.default.interface}.allowedTCPPorts = tcp;
        };

      # Headless: skip the desktop configs in dotfiles/config (kitty, umbriel, ...).
      dots.autoLinkConfig = false;
      dots.links.".config/nvim" = "config/nvim";

      # Keep: decides postgres 17 for immich, among other state formats.
      system.stateVersion = "26.05";
    };
}
