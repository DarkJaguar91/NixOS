# Aspect: secure-boot — signed boot files, using lanzaboote in place of the
# systemd-boot installer.
#
# Create the signing keys BEFORE a host imports this, or installing the boot
# loader fails. Steps are in the README under "Secure Boot and TPM unlock".
{ inputs, ... }:
{
  flake.modules.nixos.secure-boot =
    { pkgs, lib, ... }:
    {
      imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

      boot.loader.systemd-boot.enable = lib.mkForce false;
      boot.lanzaboote = {
        enable = true;
        pkiBundle = "/var/lib/sbctl";
      };

      environment.systemPackages = [ pkgs.sbctl ];
    };
}
