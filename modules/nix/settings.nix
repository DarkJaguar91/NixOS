# Aspect: base — Nix daemon, flakes, binary caches, store hygiene.
{
  flake.modules.nixos.base =
    { config, ... }:
    {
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
            "https://noctalia.cachix.org" # noctalia + umbriel
            "https://nix-community.cachix.org"
          ];
          trusted-public-keys = [
            "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
            "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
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
