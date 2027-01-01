# Aspect: desktop — viewers for images, video and PDFs, what opens by default, and
# pen apps.
{
  flake.modules.nixos.desktop =
    { pkgs, lib, ... }:
    let
      openWith = app: types: lib.genAttrs types (_: app);

      # Krita picks X11 by default, which puts the cursor away from the pen on a
      # scaled screen. Running it on Wayland fixes that.
      krita-wayland = pkgs.symlinkJoin {
        name = "krita-wayland-${pkgs.krita.version}";
        paths = [ pkgs.krita ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/krita --set-default QT_QPA_PLATFORM wayland
        '';
      };
    in
    {
      environment.systemPackages = with pkgs; [
        loupe # images
        mpv # video and audio
        papers # PDFs
        krita-wayland # drawing and painting
        rnote # handwritten notes
      ];

      xdg.mime.defaultApplications =
        openWith "org.gnome.Loupe.desktop" [
          "image/avif"
          "image/bmp"
          "image/gif"
          "image/heic"
          "image/jpeg"
          "image/jxl"
          "image/png"
          "image/svg+xml"
          "image/tiff"
          "image/webp"
        ]
        // openWith "mpv.desktop" [
          "audio/aac"
          "audio/flac"
          "audio/mp4"
          "audio/mpeg"
          "audio/ogg"
          "audio/opus"
          "audio/wav"
          "audio/x-wav"
          "video/avi"
          "video/mp4"
          "video/mpeg"
          "video/ogg"
          "video/quicktime"
          "video/webm"
          "video/x-matroska"
          "video/x-msvideo"
        ]
        // openWith "org.gnome.Papers.desktop" [ "application/pdf" ];
    };
}
