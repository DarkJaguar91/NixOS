# Kiro Crew desktop (github:kirodotdev/KiroCrew), from its release AppImage.
#
# The AppImage is unpacked at build time and run directly on the host, with
# its prebuilt Electron, Python and Node binaries loaded through nix-ld (see
# programs.nix-ld.libraries in modules/nixos/desktop/kirocrew.nix). Not
# appimageTools/appimage-run: those use a bwrap user namespace that maps only
# your uid, so root-owned paths show up as uid 65534 and the gateway's
# ownership check refuses tools like gh.
#
# src and version come from the `kirocrew` tack pin (.tack/pins.toml) through
# modules/core/packages.nix; `tack update kirocrew` moves it to the newest
# stable release. The app's own updater is left off because the store is
# read-only.
{
  lib,
  src,
  version,
  stdenvNoCC,
  squashfsTools,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  runtimeShell,
}:
stdenvNoCC.mkDerivation {
  pname = "kirocrew";
  inherit version src;

  nativeBuildInputs = [
    squashfsTools
    makeWrapper
    copyDesktopItems
  ];

  dontUnpack = true;
  # Prebuilt binaries run as shipped through nix-ld; leave them untouched.
  dontStrip = true;
  dontPatchELF = true;
  dontPatchShebangs = true;

  installPhase = ''
    runHook preInstall

    # The squashfs payload starts right after the AppImage's ELF runtime:
    # offset = e_shoff + e_shentsize * e_shnum.
    read_le() { od -An -t "u$2" -j "$1" -N "$2" "$src" | tr -d ' '; }
    offset=$(( $(read_le 40 8) + $(read_le 58 2) * $(read_le 60 2) ))
    unsquashfs -q -n -o "$offset" -d app "$src"

    mkdir -p $out/opt $out/bin $out/share
    mv app $out/opt/kirocrew
    app=$out/opt/kirocrew

    # The gateway launcher starts with #!/bin/bash, which NixOS does not
    # have; the desktop app's spawn of it otherwise fails with ENOENT.
    substituteInPlace $app/resources/backend-dist/kirocrew-backend/bin/kirocrew \
      --replace-fail '#!/bin/bash' '#!${runtimeShell}'

    # Remote ssh commands (token mint, diagnostics) are sh scripts, but ssh runs
    # them through the remote login shell, which is fish here. Ship each one
    # base64-encoded and run it with sh, so any login shell works.
    substituteInPlace $app/resources/backend-dist/kirocrew-backend/lib/python3.12/site-packages/kiro_crew/instances/token_mint.py \
      --replace-fail '        ssh_host,
            remote_command,
        ]' '        ssh_host,
            "sh -c \"$(echo "
            + __import__("base64").b64encode(remote_command.encode()).decode()
            + " | base64 -d)\"",
        ]'
    rm -f $app/resources/backend-dist/kirocrew-backend/lib/python3.12/site-packages/kiro_crew/instances/__pycache__/token_mint.*.pyc

    # Start Electron directly instead of AppRun: AppRun sets APPIMAGE, which
    # turns on the self-updater and the app's own menu-entry/icon install.
    makeWrapper $app/kirocrew-desktop $out/bin/kirocrew-desktop \
      --prefix LD_LIBRARY_PATH : $app/usr/lib \
      --unset APPIMAGE \
      --unset APPDIR

    # The `kirocrew` CLI (token, stop, gateway, ...).
    ln -s $app/resources/backend-dist/kirocrew-backend/bin/kirocrew $out/bin/kirocrew

    cp -r $app/usr/share/icons $out/share/icons

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "kirocrew-desktop";
      desktopName = "Kiro Crew";
      comment = "AI agent desktop app";
      exec = "kirocrew-desktop %U";
      icon = "kirocrew-desktop";
      startupWMClass = "kirocrew-desktop";
      categories = [ "Development" ];
      mimeTypes = [ "x-scheme-handler/kirocrew" ];
    })
  ];

  meta = {
    description = "Kiro Crew AI agent desktop app";
    homepage = "https://github.com/kirodotdev/KiroCrew";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "kirocrew-desktop";
  };
}
