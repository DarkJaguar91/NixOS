# Jellyfin media server (Plex lives in nixos/plex, currently not imported).
{
  flake.modules.nixos.server =
    { config, lib, ... }:
    {
      hardware.graphics.enable = true; # VAAPI transcoding

      services.jellyfin = {
        enable = true;
        group = "media";
        openFirewall = false; # 8096, opened on LAN + netbird only (hosts/dj-server.nix)
        dataDir = "/fast/appdata/jellyfin";
      };

      # NVENC wiring only when the host also imports the nvidia module
      services.jellyfin.hardwareAcceleration =
        lib.mkIf (lib.elem "nvidia" config.services.xserver.videoDrivers)
          {
            # writes NVENC into encoding.xml on first start
            enable = true;
            type = "nvenc";
            device = "/dev/nvidia0";
          };
      # the module's DeviceAllow only covers the device above; NVENC also
      # needs the control/uvm nodes
      systemd.services.jellyfin.serviceConfig.DeviceAllow =
        lib.mkIf (lib.elem "nvidia" config.services.xserver.videoDrivers)
          [
            "/dev/nvidiactl rw"
            "/dev/nvidia-uvm rw"
            "/dev/nvidia-uvm-tools rw"
            "/dev/nvidia-modeset rw"
          ];
    };
}
