# Luciole: noctalia's native Wayland file manager, for drag-heavy work, phones
# (MTP) and network shares. Thunar removed for now (2026-12-18).
{ inputs, ... }:
{
  flake.modules.nixos.desktop = {
    imports = [ inputs.luciole.nixosModules.default ];

    programs.luciole.enable = true;
    services.gvfs.enable = true; # trash, mounting, MTP, SMB
    services.udisks2.enable = true;
  };
}
