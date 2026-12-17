{ config, ... }:
let
  inherit (config.meta) owner;
in
{
  flake.modules.nixos.base = {
    users.users.${owner.username} = {
      isNormalUser = true;
      description = owner.fullName;
      inherit (owner) home;
      extraGroups = [
        "networkmanager"
        "wheel"
      ];
    };
    security.sudo.wheelNeedsPassword = false;
  };
}
