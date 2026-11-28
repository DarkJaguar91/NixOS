# Kiro Crew (github:kirodotdev/KiroCrew), built from its release AppImage in
# pkgs/kirocrew. Bump to the newest stable release with
# `pkgs/kirocrew/update.sh`, then rebuild.
#
# Kiro Crew drives the Claude Code ACP adapter installed here, found on PATH
# once `agent.acp_backend` is set to "claude"; it signs in through ~/.claude.
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        pkgs.claude-agent-acp
        (pkgs.callPackage ../../../pkgs/kirocrew/package.nix { })
      ];

      # Electron runtime libs for the prebuilt Kiro Crew binaries (merged with the
      # nix-ld list in base/cli-tools.nix).
      programs.nix-ld.libraries = with pkgs; [
        alsa-lib
        at-spi2-atk
        at-spi2-core
        atk
        cairo
        cups
        dbus
        expat
        gdk-pixbuf
        glib
        gtk3
        libdrm
        libgbm
        libnotify
        libsecret
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxrandr
        libxshmfence
        libxtst
        mesa
        nspr
        nss
        pango
        systemd
      ];
    };
}
