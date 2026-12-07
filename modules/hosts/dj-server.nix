# Headless server: Intel, RTX 2000 Ada, btrfs root + ZFS data pools.
# CPU: 12th Gen Intel Core i5-1235U (2P+8E, 10C/12T). It inherits the base
# default local.build.maxJobs=8 — right for this low-power mobile part; the 2
# performance cores do the real work, so don't raise it just because nproc=12.
{ config, ... }:
let
  inherit (config.flake.modules) nixos;
in
{
  flake.modules.nixos."hosts/DJServer" =
    {
      config,
      lib,
      modulesPath,
      ...
    }:
    {
      imports =
        (with nixos; [
          base
          nvidia
          netbird # mesh access alongside the PiKVM routing peer
          server
        ])
        ++ [ (modulesPath + "/installer/scan/not-detected.nix") ];

      networking.hostName = "DJServer";

      # HolyArrs media manager, native (see server/holyarrs.nix).
      local.holyarrs.enable = true;
      # Re-tag 2997/125 fps releases that judder on the Shield (see server/fps-fix.nix).
      local.fpsFix.enable = true;
      nixpkgs.hostPlatform = "x86_64-linux";

      boot.initrd.availableKernelModules = [
        "xhci_pci"
        "thunderbolt"
        "nvme"
        "ahci"
        "usb_storage"
        "usbhid"
        "sd_mod"
        "sr_mod"
      ];
      boot.kernelModules = [ "kvm-intel" ];
      hardware.cpu.intel.updateMicrocode = true;

      fileSystems."/" = {
        device = "/dev/disk/by-uuid/12a9371e-547e-4a2a-b48c-ac651ad36fc3";
        fsType = "btrfs";
      };
      fileSystems."/nix" = {
        device = "/dev/disk/by-uuid/12a9371e-547e-4a2a-b48c-ac651ad36fc3";
        fsType = "btrfs";
        options = [ "subvol=nix" ];
      };
      fileSystems."/home" = {
        device = "/dev/disk/by-uuid/12a9371e-547e-4a2a-b48c-ac651ad36fc3";
        fsType = "btrfs";
        options = [ "subvol=home" ];
      };
      fileSystems."/boot" = {
        device = "/dev/disk/by-uuid/4022-9A02";
        fsType = "vfat";
        options = [
          "fmask=0077"
          "dmask=0077"
        ];
      };
      swapDevices = [ { device = "/dev/disk/by-uuid/f35f5159-7056-4c66-9b47-d979003e9f19"; } ];

      # ZFS data pools
      networking.hostId = "b13430a2"; # required by ZFS
      boot.supportedFilesystems = [ "zfs" ];
      boot.zfs.forceImportRoot = false;
      boot.zfs.extraPools = [
        "fast"
        "media"
      ];
      # Cap the ARC at 24 GiB (default is ~all RAM); it shrinks slowly under
      # pressure, so apps like Ollama would otherwise fight it for memory.
      boot.kernelParams = [ "zfs.zfs_arc_max=${toString (24 * 1024 * 1024 * 1024)}" ];
      services.zfs = {
        autoScrub.enable = true;
        trim.enable = true;
      };

      # immich's postgres on the fast pool (dataset has mountpoint=legacy)
      fileSystems."/var/lib/postgresql" = {
        device = "fast/immich-pg";
        fsType = "zfs";
      };

      # Both ethernet ports bonded into one logical interface; balance-alb
      # needs no switch support.
      networking.networkmanager.ensureProfiles.profiles = {
        bond0 = {
          connection = {
            id = "bond0";
            type = "bond";
            interface-name = "bond0";
          };
          bond = {
            mode = "balance-alb";
            miimon = "100";
          };
          # Pin the bond to port1's permanent hardware MAC; otherwise the
          # kernel generates a random locally-administered MAC on every boot.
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
        bond0-port1 = {
          connection = {
            id = "bond0-port1";
            type = "ethernet";
            interface-name = "enp94s0";
            master = "bond0";
            slave-type = "bond";
          };
        };
        bond0-port2 = {
          connection = {
            id = "bond0-port2";
            type = "ethernet";
            interface-name = "enp95s0";
            master = "bond0";
            slave-type = "bond";
          };
        };
      };

      services.openssh = {
        enable = true;
        openFirewall = false; # 22 is LAN + netbird only, see below
      };

      # Server ports are reachable only from the LAN (bond0 above) and the
      # netbird mesh. The services in the server aggregate keep
      # openFirewall = false; their ports are listed here instead.
      # Still open on every interface: 80/443 (caddy.nix, public vhosts) and
      # netbird's own WireGuard UDP port (services.netbird openFirewall).
      networking.firewall.interfaces =
        let
          plex = config.services.plex.enable;
          tcp =
            config.services.openssh.ports
            ++ [
              2283 # immich
              5055 # seerr
              6262 # holyarrs
              8080 # sabnzbd
              8082 # homepage
              8096 # jellyfin http
              8920 # jellyfin https
              9696 # prowlarr
            ]
            ++ lib.optionals plex [
              3005 # plex companion
              8324 # plex roku
              32400 # plex
              32469 # plex dlna
            ];
        in
        {
          bond0 = {
            allowedTCPPorts = tcp;
            # discovery broadcast/multicast only makes sense on the LAN
            allowedUDPPorts = [
              1900 # ssdp (jellyfin dlna, and plex)
              7359 # jellyfin client discovery
            ]
            ++ lib.optionals plex [
              5353 # mdns (plex)
              32410 # plex gdm
              32412
              32413
              32414
            ];
          };
          ${config.services.netbird.clients.default.interface}.allowedTCPPorts = tcp;
        };

      # headless box with no geoclue-usable radios; base leaves the timezone
      # to automatic-timezoned only on desktop hosts
      time.timeZone = "America/Vancouver";

      system.stateVersion = "26.05";
    };
}
