# Rebuilding and store maintenance.
#
#   nh os switch | boot | test     build this host (NH_FILE / NH_ATTRP point at the repo)
#   nixos-rebuild switch           also works: /etc/nixos/system.nix points at the repo
#
# The `flakes` experimental feature is only needed to evaluate tack's pins
# (builtins.fetchTree on flake inputs). It isn't enabled system-wide: nh is
# wrapped to turn it on for its own evaluations. Plain nixos-rebuild needs
# `--option extra-experimental-features flakes`.
{ config, ... }:
let
  inherit (config) meta;
in
{
  flake.modules.nixos.base =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      host = config.networking.hostName;
      nh = pkgs.symlinkJoin {
        name = "nh-with-flakes-eval";
        paths = [ pkgs.nh ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/nh --suffix NIX_CONFIG $'\n' "extra-experimental-features = flakes"
        '';
        meta.mainProgram = "nh";
      };
    in
    {
      nix.settings.experimental-features = [ "nix-command" ];

      programs.nh = {
        enable = true;
        package = nh;
        # Weekly: keep the last 5 generations and anything from the past
        # week; also clears stale gcroots (result links etc.), then nix GC.
        clean = {
          enable = true;
          dates = "weekly";
          extraArgs = "--keep 5 --keep-since 7d";
        };
      };

      environment.sessionVariables = {
        NH_FILE = meta.repoPath;
        NH_ATTRP = "nixosConfigurations.${host}";
      };

      # Hard-link identical store files on a schedule (not on every build,
      # which `auto-optimise-store` would do and slows builds down).
      nix.optimise.automatic = true;

      environment.etc."nixos/system.nix".text = ''
        # Managed by ${meta.repoPath}: lets plain `nixos-rebuild` find this host.
        (import ${meta.repoPath}).nixosConfigurations.${lib.strings.escapeNixIdentifier host}
      '';
    };
}
