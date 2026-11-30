# Entry point (no flakes). Pins come from .tack (pins.toml + pins.lock.json);
# flake-parts still assembles the outputs, so `(import ./.).nixosConfigurations.<host>`
# is what `nh os switch -f` / `nixos-rebuild -f . -A` build.
let
  pins = import ./.tack { };
  inputs = pins // {
    self = {
      outPath = ./.;
      inputs = pins;
    };
  };
in
inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules)
