# Aspect: desktop — everything Canopy needs to run. Canopy is the Quickshell
# launcher, wallpaper picker and screen capture tool; its code is in chezmoi.
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    let
      # nixpkgs keeps GSettings schemas in per-package dirs that only wrapped apps
      # find. Canopy's plain Python script needs them in the normal place.
      desktopSchemas = pkgs.runCommand "desktop-gsettings-schemas" { } ''
        mkdir -p $out/share/glib-2.0
        ln -s ${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/*/glib-2.0/schemas \
          $out/share/glib-2.0/schemas
      '';
    in
    {
      environment.pathsToLink = [ "/share/glib-2.0/schemas" ];

      environment.systemPackages = with pkgs; [
        # Launcher and wallpaper picker
        quickshell
        gtk3 # gtk-launch, starts apps from the launcher
        desktopSchemas

        # Screenshots and recording
        wf-recorder
        ffmpeg
        libva-utils # vainfo, used to pick a hardware encoder
        libnotify # notify-send
        pulseaudio # pactl only; the audio server is still PipeWire
        xdg-user-dirs # xdg-user-dir, finds Pictures/Videos

        # Shared with wine-sni-bridge (Wine tray icons), which needs dbus and xlib
        (python3.withPackages (
          ps: with ps; [
            pygobject3
            pillow
            dbus-python
            xlib
          ]
        ))
      ];
    };
}
