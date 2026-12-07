# Plex Media Server (legacy; Jellyfin is the main server).
# Not imported by any host right now. To bring it back, add `plex` to a
# host's imports; its firewall ports (hosts/dj-server.nix) and homepage
# widget (server/homepage.nix) follow services.plex.enable automatically.
{
  flake.modules.nixos.plex = {
    services.plex = {
      enable = true;
      group = "media";
      openFirewall = false; # 32400 etc., opened on LAN + netbird only (hosts/dj-server.nix)
      dataDir = "/fast/appdata/plex";
      # accelerationDevices defaults to "*"; NVENC just needs the driver
      # plus Plex Pass (enable HW transcoding in Plex settings)
    };
  };
}
