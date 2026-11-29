# Epic Games Launcher (official Linux build), packaged from Epic's .deb in
# pkgs/epic-games-launcher. Bump to Epic's newest build with
# `pkgs/epic-games-launcher/update.sh`, then rebuild.
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        (pkgs.callPackage ../../../pkgs/epic-games-launcher/package.nix { })
      ];
    };
}
