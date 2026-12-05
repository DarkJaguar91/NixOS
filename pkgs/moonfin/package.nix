# Moonfin, a Jellyfin/Emby client, from the upstream release AppImage (a
# Flutter app with its own libmpv/ffmpeg bundled), run in appimageTools' FHS
# env with its desktop entry and icon pulled out.
#
# src and version come from the `moonfin` tack pin (.tack/pins.toml) through
# modules/core/packages.nix; `tack update moonfin` moves it to the newest
# release.
{
  lib,
  src,
  version,
  appimageTools,
}:
let
  pname = "moonfin";
  extracted = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm444 ${extracted}/org.moonfin.linux.desktop -t $out/share/applications
    install -Dm444 ${extracted}/usr/share/icons/hicolor/512x512/apps/org.moonfin.linux.png \
      -t $out/share/icons/hicolor/512x512/apps
  '';

  meta = {
    description = "Jellyfin & Emby media client";
    homepage = "https://github.com/Moonfin-Client/Moonfin-Core";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "moonfin";
  };
}
