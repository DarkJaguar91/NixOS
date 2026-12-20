# The brandon account, for hosts that include it.
{
  flake.modules.nixos.brandon = {
    users.users.brandon = {
      isNormalUser = true;
      description = "brandon";
      extraGroups = [ "audio" "input" "networkmanager" "video" "wheel" ];
      # Keep the password hash out of the world-readable Nix store. The ISO
      # installer writes this root-only file before the first activation; on a
      # new host, create it with `mkpasswd` before the first switch.
      hashedPasswordFile = "/etc/ryoku/user-password.hash";
    };

    security.sudo.wheelNeedsPassword = false;
  };
}
