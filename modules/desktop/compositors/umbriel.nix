# Umbriel Wayland compositor (desktop.compositor = "umbriel"). Config:
# dotfiles/config/umbriel, based on upstream's examples/config.toml.
{ inputs, ... }:
{
  flake.modules.nixos.desktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ inputs.umbriel.nixosModules.default ];

      options.desktop.compositors.umbriel.enable = lib.mkOption {
        type = lib.types.bool;
        readOnly = true;
        default = config.desktop.compositor == "umbriel";
        description = "Whether umbriel is this host's compositor (set desktop.compositor).";
      };

      config = lib.mkIf config.desktop.compositors.umbriel.enable {
        programs.umbriel = {
          enable = true;
          package = inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default;
        };

        desktop.sessionTarget = "umbriel-session.target";

        dots.links.".config/umbriel" = "config/umbriel";
      };
    };
}
