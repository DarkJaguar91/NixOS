# Prowlarr (indexers) and SABnzbd (downloader) behind HolyArrs.
{
  flake.modules.nixos.server =
    { lib, ... }:
    {
      # Prowlarr runs as a DynamicUser; a custom dataDir gets bind-mounted
      # root-owned and the service can't write, so its tiny state stays in
      # /var/lib.
      services.prowlarr = {
        enable = true;
        openFirewall = false; # 9696, LAN + netbird only (hosts/DJServer)
      };

      # State in /var/lib/sabnzbd; download folders (/media/downloads) are
      # set in the web UI.
      services.sabnzbd = {
        enable = true;
        group = "media";
        openFirewall = false; # 8080, LAN + netbird only (hosts/DJServer)
        allowConfigWrite = true; # let the web UI save settings
        settings.misc = {
          host = "0.0.0.0"; # default 127.0.0.1 is unreachable from the LAN
          # unset, completed folders inherit the service umask (700) and
          # holyarrs can't enter them to import
          permissions = "775";
        };
      };
      # Default 0022 makes download folders 755, so holyarrs (media group)
      # can't move or clean up finished downloads.
      systemd.services.sabnzbd.serviceConfig.UMask = lib.mkForce "0002";

      # HolyArrs imports finished downloads within minutes, so anything in
      # complete/ after a week is a leftover (upgraded or rejected).
      # systemd-tmpfiles-clean (daily) removes entries untouched for 7 days.
      systemd.tmpfiles.rules = [ "e /media/downloads/complete - - - 7d" ];
    };
}
