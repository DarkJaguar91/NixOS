# Epic Games Launcher for Linux, from Epic's official .deb.
#
# A WebKitGTK app: the binary is patched against nixpkgs' webkitgtk_4_1 and
# friends with autoPatchelfHook, and wrapped for GTK/GIO (schemas, TLS through
# glib-networking). The tray icon's libayatana-appindicator is dlopen'd, so it
# goes in runtimeDependencies.
#
# The version is pinned in ./sources.json; ./update.sh follows Epic's public
# download link to the newest build.
{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  webkitgtk_4_1,
  gtk3,
  glib,
  glib-networking,
  libsoup_3,
  cairo,
  gdk-pixbuf,
  dbus,
  libx11,
  libayatana-appindicator,
}:
let
  source = lib.importJSON ./sources.json;
in
stdenv.mkDerivation {
  pname = "epic-games-launcher";
  inherit (source) version;

  src = fetchurl { inherit (source) url hash; };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    wrapGAppsHook3
  ];

  buildInputs = [
    webkitgtk_4_1
    gtk3
    glib
    glib-networking
    libsoup_3
    cairo
    gdk-pixbuf
    dbus
    libx11
    stdenv.cc.cc.lib
  ];

  runtimeDependencies = [ libayatana-appindicator ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x $src .
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out
    cp -r usr/* $out/

    # The binary looks for libEOSSDK next to the install, not on a system path.
    addAutoPatchelfSearchPath $out/lib/epic-games-launcher

    runHook postInstall
  '';

  meta = {
    description = "Epic Games Launcher (official Linux build)";
    homepage = "https://store.epicgames.com/";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "EpicGamesLauncher";
  };
}
