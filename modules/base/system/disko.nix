# Declarative disk layouts (disko), for reinstalling a host from scratch.
# Each host describes its system disk in modules/hosts/<host>/disko.nix.
# Data disks (DarkJaguar /storage, DJServer's ZFS pools) are left out on
# purpose so a reinstall can never touch them.
#
# disko.enableConfig picks who owns fileSystems:
#   false (default)  the host's UUID mounts in hardware.nix. For machines
#                    installed before disko; the layout is only a recipe.
#   true             disko's mounts (by partition label). Set this only on a
#                    host whose disk disko itself formatted, or it won't boot.
#
# Reinstall a host (booted from the NixOS ISO, network up, as root):
#   1. In this repo, set `disko.enableConfig = true;` in the host's disko.nix,
#      and commit it.
#   2. git clone <repo> /tmp/nixos && cd /tmp/nixos
#   3. export NIX_CONFIG="extra-experimental-features = flakes nix-command"
#   4. $(nix-build -A nixosConfigurations.<host>.config.system.build.diskoScript)
#        WIPES the disk named in the host's disko.nix, then mounts it on /mnt.
#   5. nixos-install --no-root-passwd \
#        --system $(nix-build -A nixosConfigurations.<host>.config.system.build.toplevel)
#   6. nixos-enter --root /mnt -c 'passwd <user>'
#        No password is declared in the config, so set one before rebooting.
#   7. Reboot, then clone the repo to ~/.config/NixOS.
{ inputs, ... }:
{
  flake.modules.nixos.base =
    { lib, ... }:
    {
      imports = [ inputs.disko.nixosModules.disko ];

      disko.enableConfig = lib.mkDefault false;
    };
}
