# Sonarr, Radarr, Prowlarr, SABnzbd — the download/automation stack.
{
  flake.modules.nixos.server = { config, lib, ... }: {
    users.groups.media = { };

    services = {
      # Off while trying HolyArrs on its own; set back to true to restore.
      sonarr = {
        enable = false;
        group = "media";
        openFirewall = false; # 8989, opened on LAN + netbird only (hosts/dj-server.nix)
        dataDir = "/fast/appdata/sonarr";
      };

      radarr = {
        enable = false; # off while trying HolyArrs (see sonarr)
        group = "media";
        openFirewall = false; # 7878, opened on LAN + netbird only (hosts/dj-server.nix)
        dataDir = "/fast/appdata/radarr";
      };

      # prowlarr runs as a DynamicUser; a custom dataDir gets bind-mounted
      # root-owned over /var/lib/private/prowlarr and systemd won't fix
      # ownership of mount points, so the service can't write. State is
      # tiny (indexer defs) — keep it on the root disk.
      prowlarr = {
        enable = true;
        openFirewall = false; # 9696, opened on LAN + netbird only (hosts/dj-server.nix)
      };

      bazarr = {
        enable = true;
        group = "media";
        openFirewall = false; # 6767, opened on LAN + netbird only (hosts/dj-server.nix)
        dataDir = "/fast/appdata/bazarr";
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
          # sonarr/radarr can't enter them to import
          permissions = "775";
        };
      };
    };

    # the sonarr module only creates dataDir when it's the default path
    # (radarr's module ships an equivalent rule; sonarr's doesn't)
    systemd.tmpfiles.rules = lib.optional config.services.sonarr.enable "d /fast/appdata/sonarr 0700 sonarr media -";

    # Default umask 0022 makes library folders 755, so other media-group
    # services (holyarrs) can't create season folders or replace files.
    # mkForce: the upstream radarr module hard-codes 0022.
    systemd.services =
      lib.genAttrs
        (lib.filter (s: config.services.${s}.enable) [
          "sonarr"
          "radarr"
          "bazarr"
          "sabnzbd"
        ])
        (_: {
          serviceConfig.UMask = lib.mkForce "0002";
        });
  };
}
