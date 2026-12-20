# Nix daemon, flakes, garbage collection and store optimisation.
{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      nix.package = pkgs.nixVersions.latest;
      nix.settings.experimental-features = [ "nix-command" "flakes" ];
      nixpkgs.config.allowUnfree = true;

      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 14d";
      };

      nix.optimise = {
        automatic = true;
        dates = [ "weekly" ];
      };

      nix.settings.auto-optimise-store = true;
    };
}
