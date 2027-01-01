# Small helper so host files stay one-liners:
#   flake.nixosConfigurations.foo = config.flake.lib.mkHost "foo";
# which builds a system from `flake.modules.nixos.host-foo`.
{
  inputs,
  config,
  lib,
  ...
}:
{
  options.flake.lib = lib.mkOption {
    type = lib.types.attrsOf lib.types.raw;
    default = { };
  };

  config.flake.lib.mkHost =
    name:
    inputs.nixpkgs.lib.nixosSystem {
      specialArgs = { inherit inputs; };
      modules = [
        config.flake.modules.nixos."host-${name}"
        { networking.hostName = lib.mkDefault name; }
      ];
    };
}
