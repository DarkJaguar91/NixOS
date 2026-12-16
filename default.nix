# Entry point. Pins come from tack (.tack/); every .nix file under ./modules
# is a flake-parts module, auto-loaded by import-tree. No flake.nix.
#
# Rebuild:  sudo nixos-rebuild switch -f ~/.config/NixOS -A nixosConfigurations.<host>
let
  inputs = import ./.tack;
  self = {
    outPath = toString ./.;
    inherit inputs;
  };
in
(inputs.flake-parts.lib.evalFlakeModule {
  inputs = inputs // { inherit self; };
  inherit self;
  moduleLocation = toString ./default.nix;
} (inputs.import-tree ./modules)).config.flake
