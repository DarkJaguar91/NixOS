# Herdr desktop app (`herdr-app`) from the upstream release binary instead of
# the nixpkgs source build (which lags upstream). It finds herdr-core as `hc`
# on PATH (pkgs/herdr-core).
#
# src and version come from the `herdr-desktop` tack pin (.tack/pins.toml)
# through modules/core/packages.nix; `tack update herdr-desktop` moves it to the
# newest release.
{
  lib,
  stdenv,
  src,
  version,
  autoPatchelfHook,
  copyDesktopItems,
  makeDesktopItem,
  libxcb,
  libxkbcommon,
  libGL,
  vulkan-loader,
  wayland,
}:
stdenv.mkDerivation {
  pname = "herdr-desktop";
  inherit src version;

  nativeBuildInputs = [
    autoPatchelfHook
    copyDesktopItems
  ];
  buildInputs = [
    libxcb
    libxkbcommon
    stdenv.cc.cc.lib
  ];

  dontConfigure = true;
  dontBuild = true;

  desktopItems = [
    (makeDesktopItem {
      name = "herdr-app";
      desktopName = "Herdr";
      comment = "Terminals and coding agents that keep running";
      exec = "herdr-app";
      icon = "herdr-app";
      terminal = false;
      categories = [ "Development" ];
      startupWMClass = "herdr-app";
    })
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 herdr-app $out/bin/herdr-app
    install -Dm644 herdr-app.svg $out/share/icons/hicolor/scalable/apps/herdr-app.svg
    install -Dm644 LICENSE THIRD-PARTY-NOTICES -t $out/share/licenses/herdr-desktop
    runHook postInstall
  '';

  # wgpu (Vulkan, OpenGL fallback) and the Wayland backend dlopen these. A
  # RUNPATH entry, not LD_LIBRARY_PATH, so it doesn't leak into terminals.
  # Via runtimeDependencies, not a postFixup `patchelf --add-rpath`:
  # autoPatchelfHook runs after postFixup and rewrites RUNPATH, dropping them.
  runtimeDependencies = [
    libGL
    vulkan-loader
    wayland
  ];

  meta = {
    description = "Desktop app for persistent terminals and coding agents";
    homepage = "https://github.com/herdrdev/herdr-app";
    license = with lib.licenses; [ asl20 ofl mit ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "herdr-app";
  };
}
