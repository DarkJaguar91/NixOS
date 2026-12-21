# Luciole, Noctalia's native Wayland file manager: the default for folders and
# the Open/Save file picker in every Ryoku session. Trash and remote folders
# rely on GVfs, which the gui aspect enables.
{ inputs, ... }:

{
  flake.modules.nixos.ryoku =
    { config, lib, ... }:
    let
      fileChooser = lib.mkForce [ "luciole" "gtk" ];
    in
    {
      imports = [ inputs.luciole.nixosModules.default ];

      programs.luciole.enable = true;

      nix.settings = {
        extra-substituters = [ "https://noctalia.cachix.org" ];
        extra-trusted-public-keys = [ "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=" ];
      };

      # Ryoku pins the chooser to gtk; GTK stays as the fallback backend.
      xdg.portal = {
        extraPortals = [ config.programs.luciole.package ];
        config.umbriel."org.freedesktop.impl.portal.FileChooser" = fileChooser;
        config.hyprland."org.freedesktop.impl.portal.FileChooser" = fileChooser;
        config.niri."org.freedesktop.impl.portal.FileChooser" = fileChooser;
      };

      # Folders opened from other apps. Ryoku's Super+E role is separate: it
      # lives in desktop.json (desktop.apps.files), kept in dotfiles/ryoku.
      xdg.mime.defaultApplications."inode/directory" = "dev.noctalia.luciole.desktop";
    };
}
