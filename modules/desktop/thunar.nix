# Thunar: GUI file manager for drag-heavy work, phones (MTP) and network
# shares. GTK3, so noctalia's adw-gtk3 theming covers it.
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      programs.thunar = {
        enable = true;
        plugins = with pkgs; [
          thunar-archive-plugin # right-click extract/compress
          thunar-volman # react to plugged-in drives
        ];
      };
      programs.xfconf.enable = true; # Thunar stores its preferences in xfconf
      services.tumbler.enable = true; # thumbnails
      services.gvfs.enable = true; # trash, mounting, MTP, SMB
      services.udisks2.enable = true;

      environment.systemPackages = [ pkgs.file-roller ]; # archive backend for the plugin
    };
}
