# Graphical apps and desktop helpers. Leave this out on headless hosts.
{
  flake.modules.nixos.gui =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        gpu-screen-recorder-ui
        mission-center
        nwg-look
        wlsunset

        # Thumbnails for file managers
        tumbler
        ffmpegthumbnailer
      ];

      services.blueman.enable = true;
      services.gvfs.enable = true;
    };
}
