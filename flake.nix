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

    # Desktop (upstream flakes so we track main, not the nixpkgs snapshot)
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # My fork: touchscreen swipes, scrolling the overview by touch, and a pen fix.
    # Umbriel, Luciole and the portal are now developed in noctalia-dev/pollen, and
    # their old repos get no more changes. Switch to it once it has NixOS modules
    # (discussion 30) and these are fixed there:
    # https://github.com/noctalia-dev/pollen/discussions/36
    # https://github.com/noctalia-dev/pollen/discussions/37
    # https://github.com/noctalia-dev/pollen/discussions/38
    umbriel = {
      url = "github:DarkJaguar91/umbriel?ref=feat/touch-combined";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
