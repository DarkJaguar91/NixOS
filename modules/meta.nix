# Facts about the person who owns these machines, shared by every module.
#
# `owner.home` is the single source of truth for the home directory: the user
# account, the dotfile links and the repo location are all derived from it, so
# moving home means changing it here and nowhere else.
{ lib, flake-parts-lib, config, ... }:
let
  inherit (lib) mkOption types;
in
{
  options.flake = flake-parts-lib.mkSubmoduleOptions {
    meta = mkOption {
      description = "Owner and repo facts shared by all modules.";
      type = types.submodule (
        { config, ... }:
        {
          options = {
            owner = {
              username = mkOption { type = types.str; };
              name = mkOption {
                type = types.str;
                description = "Full name, used as the account description.";
              };
              home = mkOption {
                type = types.str;
                default = "/home/${config.owner.username}";
                defaultText = lib.literalExpression ''"/home/''${owner.username}"'';
              };
            };

            repoPath = mkOption {
              type = types.str;
              default = "${config.owner.home}/.config/NixOS";
              defaultText = lib.literalExpression ''"''${owner.home}/.config/NixOS"'';
              description = "Where this repo is checked out on every host; /etc/nixos links here.";
            };
          };
        }
      );
    };
  };

  config.flake.meta.owner = {
    username = "brandon";
    name = "Brandon Talbot";
  };
}
