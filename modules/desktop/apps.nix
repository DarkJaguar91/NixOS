# Apps that need nothing beyond being installed or enabled. Anything with its
# own configuration (env vars, services, patches) gets its own file instead.
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      programs.firefox.enable = true;

      environment.systemPackages = with pkgs; [
        kitty
        discord
        pear-desktop # YouTube Music client
        mpv
        yt-dlp # lets mpv play YouTube etc. URLs
        pulseaudio # pactl only (PipeWire is the server); haptics app needs it
        kdePackages.breeze # breeze_cursors
      ];

      dots.links = {
        ".config/kitty" = "config/kitty";
        ".config/mpv" = "config/mpv";
      };

      environment.sessionVariables = {
        # chromium/electron apps run native Wayland
        NIXOS_OZONE_WL = "1";
        # compositors fall back to a "default" cursor theme that isn't installed,
        # which can leave the cursor invisible
        XCURSOR_THEME = "breeze_cursors";
        XCURSOR_SIZE = "24";
      };
    };
}
