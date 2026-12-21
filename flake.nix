{
  description = "Ryoku on NixOS";

  inputs = {
    # Keep normal moving branch URLs here. The installer points ryoku.url at
    # main and writes a lock file pinned to the
    # exact revisions tested by the ISO, so future `nix flake update` calls can
    # advance normally instead of pinning users forever.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    ryoku.url = "github:Ryoku-dev/Ryoku-on-NixOS/main";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    import-tree.url = "github:vic/import-tree";

    # Noctalia's file manager. The cachix branch tracks the newest commit CI
    # has cached; no nixpkgs.follows, which would miss the binary cache.
    luciole.url = "github:noctalia-dev/luciole/cachix";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Dendritic layout: every .nix file under ./modules is a flake-parts module.
  # Paths containing `/_` (e.g. _hardware-configuration.nix) are skipped and
  # imported explicitly instead. See README.md.
  outputs = inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
