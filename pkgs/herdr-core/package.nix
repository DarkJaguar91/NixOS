# herdr-core (`hc`), the daemon that keeps terminals and coding agents alive,
# from the upstream static release binary instead of the nixpkgs source build
# (which lags upstream).
#
# src and version come from the `herdr-core` tack pin (.tack/pins.toml) through
# modules/core/packages.nix; `tack update herdr-core` moves it to the newest
# release.
{
  lib,
  stdenvNoCC,
  src,
  version,
}:
stdenvNoCC.mkDerivation {
  pname = "herdr-core";
  inherit src version;

  # The pin keeps the tarball whole (it has no top-level folder).
  unpackPhase = ''
    runHook preUnpack
    tar -xzf $src
    runHook postUnpack
  '';

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 herdr-core $out/bin/herdr-core
    ln -s herdr-core $out/bin/hc
    install -Dm644 LICENSE THIRD-PARTY-NOTICES -t $out/share/licenses/herdr-core
    runHook postInstall
  '';

  meta = {
    description = "Persistent terminals and coding agents (core daemon)";
    homepage = "https://github.com/herdrdev/herdr-core";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "hc";
  };
}
