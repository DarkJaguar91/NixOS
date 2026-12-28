{
  description = "Brandon's NixOS hosts";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    # Kernel only (PX13, DarkJaguar); everything else stays on stable.
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    import-tree.url = "github:vic/import-tree";

    # Tracks main for umbriel integration that hasn't been released yet
    # (native screenshots, screen capture v1). Bump with umbriel.
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Brandon's own shell (bar, launcher, lock screen…), replacing noctalia.
    # Tracks main; `nix flake update ariel` pulls new commits.
    ariel = {
      url = "github:DarkJaguar91/ariel";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pinned to releases; bump the tag to update
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter/v1.7.3";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Tracks main on purpose (Brandon contributes upstream)
    umbriel = {
      url = "git+https://github.com/noctalia-dev/umbriel?submodules=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Pinned to releases; bump the tag to update
    luciole = {
      url = "github:noctalia-dev/luciole/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Exact commit, source reviewed 2026-12-18 (no releases yet). Re-review before bumping.
    xembsni = {
      url = "github:jmylchreest/xembsni/1501eb54a145ba36abd8c35eadc90370e69e4de4";
      flake = false;
    };

    # Brandon's own branch (Flux keyboard software). Tracks the branch head;
    # `nix flake update keyglass` pulls new commits.
    keyglass = {
      url = "github:DarkJaguar91/keyglass/feat/umbriel-focus";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Everything Claude Code (ECC). Pinned to releases; bump the tag to update.
    # Only the skills listed in claudeCode.skills are linked (modules/base/claude-code.nix).
    ecc = {
      url = "github:affaan-m/ECC/v2.2.3";
      flake = false;
    };

    # Pinned to releases; bump the tag to update (github.com/nix-community/disko/releases)
    disko = {
      url = "github:nix-community/disko/v1.13.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # Every .nix file under ./modules is a flake-parts module, auto-loaded by
  # import-tree. Rebuild: nh os switch (see modules/base/system/rebuild.nix).
  outputs =
    inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
