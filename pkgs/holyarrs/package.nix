# HolyArrs, from the upstream release: one static Go binary with the web UI
# built in (the same program the Docker image runs from `scratch`).
#
# The version is pinned in ./sources.json; ./update.sh pins the newest release.
{
  lib,
  stdenvNoCC,
  fetchurl,
}:
let
  source = lib.importJSON ./sources.json;
in
stdenvNoCC.mkDerivation {
  pname = "holyarrs";
  inherit (source) version;

  src = fetchurl { inherit (source) url hash; };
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
