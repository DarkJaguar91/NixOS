{
  description = "Brandon's NixOS configurations (dendritic / flake-parts)";

  # Every .nix file under ./modules is a flake-parts module, auto-imported by
  # import-tree. Files/dirs whose path contains a segment starting with `_`
  # are ignored, which is handy for scratch work.
  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    import-tree.url = "github:vic/import-tree";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Secure Boot. Pinned to a release, because this writes the boot loader.
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Desktop: compositor, shell, settings, login and lock screen, file manager.
    # My fork's combined branch: touchscreen swipes, scrolling the overview by touch,
    # and a pen fix. Switch to github:noctalia-dev/pollen once these are in:
    # https://github.com/noctalia-dev/pollen/discussions/36
    # https://github.com/noctalia-dev/pollen/discussions/37
    # https://github.com/noctalia-dev/pollen/discussions/38
    pollen = {
      url = "github:DarkJaguar91/pollen?ref=feat/touch-combined";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
