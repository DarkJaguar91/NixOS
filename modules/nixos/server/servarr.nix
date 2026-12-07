# Prowlarr and SABnzbd: indexers and the downloader behind HolyArrs
# (Sonarr, Radarr, Bazarr and Recyclarr were replaced by HolyArrs).
{
  flake.modules.nixos.server = { lib, ... }: {
    users.groups.media = { };

    services = {
      # prowlarr runs as a DynamicUser; a custom dataDir gets bind-mounted
      # root-owned over /var/lib/private/prowlarr and systemd won't fix
      # ownership of mount points, so the service can't write. State is
      # tiny (indexer defs) — keep it on the root disk.
      prowlarr = {
        enable = true;
        openFirewall = false; # 9696, opened on LAN + netbird only (hosts/dj-server.nix)
      };

      sabnzbd = {
        enable = true;
        group = "media";
        openFirewall = false; # 8080, opened on LAN + netbird only (hosts/dj-server.nix)
        # stateDir is a name under /var/lib, not an absolute path — state
        # (config, queue metadata) stays on the root disk; downloads get
        # pointed at the media pool in the web UI
        allowConfigWrite = true; # let the web UI save settings
        settings.misc = {
          host = "0.0.0.0"; # default 127.0.0.1 is LAN-inaccessible
          # unset, completed folders inherit the service umask (700) and
          # holyarrs can't enter them to import
          permissions = "775";
        };
      };
    };

    # HolyArrs imports finished downloads within minutes (hardlink or copy),
    # so anything in complete/ after a week is a leftover: an older copy that
    # has since been upgraded, or an import that was turned down.
    # systemd-tmpfiles-clean (daily) removes entries untouched for 7 days.
    systemd.tmpfiles.rules = [ "e /media/downloads/complete - - - 7d" ];

    # Default umask 0022 makes download folders 755, so other media-group
    # services (holyarrs) can't move or clean up finished downloads.
    systemd.services.sabnzbd.serviceConfig.UMask = lib.mkForce "0002";
  };
}
