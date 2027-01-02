# Aspect: base — Nix daemon, flakes, binary caches, store hygiene.
{
  flake.modules.nixos.base = _: {
    nixpkgs.config.allowUnfree = true;

    nix = {
      channel.enable = false; # flakes only
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        auto-optimise-store = true;
        trusted-users = [ "@wheel" ];
        substituters = [
          "https://cache.nixos.org"
          "https://nix-community.cachix.org"
        ];
        trusted-public-keys = [
          "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        ];
      };
    };

    # `nh os switch`, `nh clean` — nicer rebuilds + garbage collection.
    programs.nh = {
      enable = true;
      flake = "/home/brandon/nixos-config";
      clean = {
        enable = true;
        extraArgs = "--keep-since 14d --keep 5";
      };
    };
  };
}
