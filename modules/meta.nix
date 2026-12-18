# Facts about this config that other modules read via `config.meta`.
{ config, lib, ... }:
let
  inherit (lib) mkOption types;
  cfg = config.meta;
in
{
  options.meta = {
    owner = {
      username = mkOption { type = types.str; };
      fullName = mkOption { type = types.str; };
      email = mkOption { type = types.str; };
      home = mkOption {
        type = types.str;
        default = "/home/${cfg.owner.username}";
      };
    };
    repoPath = mkOption {
      type = types.str;
      default = "${cfg.owner.home}/.config/NixOS";
      description = "Where this repo is checked out on every host.";
    };
  };

  config.meta.owner = {
    username = "brandon";
    fullName = "Brandon Talbot";
    email = "bjtal91@gmail.com"; # Let's Encrypt notices (server/caddy.nix)
  };
}
