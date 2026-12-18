# Jellyfin with NVENC transcoding (needs the nvidia module). Data on the fast
# pool; libraries are /media/{tv,anime,movies}, set up in the web UI.
{
  flake.modules.nixos.server = {
    services.jellyfin = {
      enable = true;
      group = "media";
      openFirewall = false; # 8096, LAN + netbird only (hosts/DJServer)
      dataDir = "/fast/appdata/jellyfin";
      hardwareAcceleration = {
        enable = true; # writes NVENC into encoding.xml on first start
        type = "nvenc";
        device = "/dev/nvidia0";
      };
    };

    # The module's DeviceAllow only covers the device above; NVENC also needs
    # the control and uvm nodes.
    systemd.services.jellyfin.serviceConfig.DeviceAllow = [
      "/dev/nvidiactl rw"
      "/dev/nvidia-uvm rw"
      "/dev/nvidia-uvm-tools rw"
      "/dev/nvidia-modeset rw"
    ];
  };
}
