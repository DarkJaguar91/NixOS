# Herdr desktop app (`herdr-app`): tabs onto terminals and coding agents kept
# alive by herdr-core on this and the other hosts (base/ai.nix).
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.herdr-desktop ];
    };
}
