# Aspect: desktop — viewers for images, video and PDFs, and what opens by default.
{
  flake.modules.nixos.desktop =
    { pkgs, lib, ... }:
    let
      openWith = app: types: lib.genAttrs types (_: app);
    in
    {
      environment.systemPackages = with pkgs; [
        loupe # images
        mpv # video and audio
        papers # PDFs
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
