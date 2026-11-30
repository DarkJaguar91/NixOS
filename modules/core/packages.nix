# Every pkgs/<name>/package.nix becomes pkgs.<name> on every host, via an
# overlay on the base aggregate. Only package.nix is loaded: a folder that has
# one is not searched further, so pkgs/xr-viewer/src and friends are ignored.
# These win over a nixpkgs attribute of the same name (nixpkgs also ships
# kirocrew and epic-games-launcher).
#
# A tack pin with the same name as the folder (inputs.<name>) is passed in as
# `src` and `version`, so `tack update <name>` bumps the package; see the
# fixed pins in .tack/pins.toml.
{ inputs, ... }:
{
  flake.modules.nixos.base = {
    nixpkgs.overlays = [
      (
        final: prev:
        prev.lib.packagesFromDirectoryRecursive {
          callPackage =
            path: args:
            let
              name = baseNameOf (dirOf path);
            in
            final.callPackage path (
              prev.lib.optionalAttrs (inputs ? ${name}) {
                src = inputs.${name};
                inherit (inputs._meta.${name}) version;
              }
              // args
            );
          directory = ../../pkgs;
        }
      )
    ];
  };
}
