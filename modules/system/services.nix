# Small system services every host gets.
{
  flake.modules.nixos.base = {
    zramSwap.enable = true;
  };
}
