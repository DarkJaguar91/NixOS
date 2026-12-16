{
  # Compressed swap in RAM (zstd). Also gives the kernel somewhere to push
  # cold pages instead of dropping file cache under memory pressure.
  flake.modules.nixos.base.zramSwap.enable = true;
}
