{ config, ... }:
let
  inherit (config.meta) owner repoPath;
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

    # The repo lives in the owner's home; point /etc/nixos at it. `L` (not
    # `L+`) never replaces an existing /etc/nixos, such as a fresh install's.
    systemd.tmpfiles.rules = [ "L /etc/nixos - - - - ${repoPath}" ];
  };
}
