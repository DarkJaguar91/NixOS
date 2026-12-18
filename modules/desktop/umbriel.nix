# Umbriel Wayland compositor. Config: dotfiles/config/umbriel (auto-linked to
# ~/.config/umbriel), based on upstream's examples/config.toml.
{ inputs, ... }:
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      imports = [ inputs.umbriel.nixosModules.default ];

      programs.umbriel = {
        enable = true;
        package = inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default;
      };
    };
}
