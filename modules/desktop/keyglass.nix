# Keyglass: software for the Flux keyboard (the one with a screen). Installs
# Keyglass Studio, the udev rules for the keyboard and its RP2040 boot loader,
# and the keyglassd user service started at login.
{ inputs, ... }:
{
  flake.modules.nixos.desktop = {
    imports = [ inputs.keyglass.nixosModules.default ];

    programs.keyglass.enable = true;
  };
}
