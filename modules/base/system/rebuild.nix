# Rebuilding and store maintenance.
#
#   nh os switch | boot | test     build this host (programs.nh.flake points at the repo)
#   nixos-rebuild switch --flake /etc/nixos
#                                  also works: /etc/nixos links to the repo, and the
#                                  host is picked from the hostname
#   nix flake update               bump inputs (as the owner, in the repo)
{ config, ... }:
let
  inherit (config) meta;
in
{
  flake.modules.nixos.base = {
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];

    programs.nh = {
      enable = true;
      flake = meta.repoPath;
      # Weekly: keep the last 5 generations and anything from the past
      # week; also clears stale gcroots (result links etc.), then nix GC.
      clean = {
        enable = true;
        dates = "weekly";
        extraArgs = "--keep 5 --keep-since 7d";
      };
    };

    # Hard-link identical store files on a schedule (not on every build,
    # which `auto-optimise-store` would do and slows builds down).
    nix.optimise.automatic = true;
  };
}
