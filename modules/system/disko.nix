# Enables disko for hosts that include the `disko` aspect. The layout itself is
# per host: each host defines `disko.devices` in its own directory (e.g.
# hosts/px13/disko.nix). See README.md for the install steps.
{ inputs, ... }:
{
  flake.modules.nixos.disko = {
    imports = [ inputs.disko.nixosModules.disko ];
  };
}
