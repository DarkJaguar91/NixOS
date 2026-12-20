# The owner's account (see meta.nix), for hosts that include it.
{ config, ... }:
let
  inherit (config.flake.meta) owner repoPath;
in
{
  flake.modules.nixos.owner = {
    users.users.${owner.username} = {
      isNormalUser = true;
      description = owner.name;
      home = owner.home;
      extraGroups = [ "audio" "input" "networkmanager" "video" "wheel" ];
      # Only used when the account is first created (mutableUsers is on, so
      # NixOS never touches an existing password). This repo is public, so
      # change it with `passwd` right after the first login on a new host.
      initialPassword = "changeme";
    };

    security.sudo.wheelNeedsPassword = false;

    # The repo lives in the owner's home; point /etc/nixos at it. `L` (not
    # `L+`) never replaces an existing /etc/nixos, such as a fresh install's.
    systemd.tmpfiles.rules = [ "L /etc/nixos - - - - ${repoPath}" ];
  };
}
