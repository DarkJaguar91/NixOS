# Wine tray icons in the shell's tray. Wine only speaks the old X11 (XEmbed)
# tray protocol; with no X11 tray to dock into it shows each icon as a tiny
# untitled window. xembsni owns the X11 tray on Xwayland and republishes every
# docked icon as a StatusNotifierItem, which noctalia's tray shows; clicks,
# scrolls and menus are sent back to the icon. Compositor- and shell-agnostic.
#
# Pinned to an exact, reviewed commit (.tack/pins.toml): the project is young
# and has no releases, so re-read the diff before bumping it.
{ inputs, ... }:
{
  flake.modules.nixos.gaming =
    { lib, pkgs, ... }:
    let
      xembsni = pkgs.rustPlatform.buildRustPackage {
        pname = "xembsni";
        version = "0.0.1-unstable-2026-11-11";
        src = inputs.xembsni;
        cargoLock.lockFile = "${inputs.xembsni}/Cargo.lock";
        cargoBuildFlags = [
          "-p"
          "xembsni"
        ];
        # the tests need Xvfb and a D-Bus session
        doCheck = false;
        meta.mainProgram = "xembsni";
      };
    in
    {
      systemd.user.services.xembsni = {
        description = "Bridge X11 (Wine) tray icons to the StatusNotifierItem tray";
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        wantedBy = [ "graphical-session.target" ];
        serviceConfig = {
          # connecting starts Xwayland on demand; the session exports DISPLAY
          ExecStart = lib.getExe xembsni;
          Restart = "on-failure";
          RestartSec = 2;
        };
      };
    };
}
