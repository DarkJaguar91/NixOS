{
  flake.modules.nixos.base = {
    nixpkgs.config.allowUnfree = true;
    programs.tack.enable = true;
  };
}
