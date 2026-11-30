# Every pkgs/<name>/package.nix becomes pkgs.<name> on every host, via an
# overlay on the base aggregate. Only package.nix is loaded: a folder that has
# one is not searched further, so pkgs/xr-viewer/src and friends are ignored.
# These win over a nixpkgs attribute of the same name (nixpkgs also ships
# kirocrew and epic-games-launcher).
{
  flake.modules.nixos.base = {
    nixpkgs.overlays = [
      (
        final: prev:
        prev.lib.packagesFromDirectoryRecursive {
          inherit (final) callPackage;
          directory = ../../pkgs;
        }
      )
    ];
  };
}
