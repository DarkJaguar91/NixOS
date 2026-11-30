# HolyArrs, from the upstream release: one static Go binary with the web UI
# built in (the same program the Docker image runs from `scratch`).
#
# src and version come from the `holyarrs` tack pin (.tack/pins.toml) through
# modules/core/packages.nix; `tack update holyarrs` moves it to the newest
# release.
{
  lib,
  src,
  version,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation {
  pname = "holyarrs";
  inherit version src;
  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/holyarrs
    runHook postInstall
  '';

  meta = {
    description = "All-in-one media manager (movies, shows, music, subtitles)";
    homepage = "https://github.com/HolyArrs/HolyArrs";
    license = lib.licenses.agpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "holyarrs";
  };
}
