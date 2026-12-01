# nh wraps nixos-rebuild with nicer output (nom) and diffs (nvd), and
# handles generation cleanup so nix.gc isn't needed.
#
# No flakes: NH_FILE/NH_ATTRP point a bare `nh os switch` at this host's
# entry in the repo's default.nix (same as `nh os switch -f <repo>
# nixosConfigurations.<host>`).
{ config, ... }:
let
  inherit (config.flake.meta) repoPath;
in
{
  flake.modules.nixos.base =
    { config, pkgs, ... }:
    {
      environment.sessionVariables = {
        NH_FILE = repoPath;
        NH_ATTRP = "nixosConfigurations.${config.networking.hostName}";
      };

      programs.nh = {
        enable = true;
        clean = {
          enable = true;
          extraArgs = "--keep 5 --keep-since 7d";
        };
      };

      environment.systemPackages = with pkgs; [
        nix-output-monitor
        nvd
        tack # manage the repo's input pins (.tack/)
      ];
    };
}
