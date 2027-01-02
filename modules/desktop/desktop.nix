# Aspect: desktop — Pollen: the Umbriel compositor, desktop shell, login and lock
# screen, and Luciole. Follows docs/install-nixos.md in the Pollen repo.
# Only hosts that import `desktop` get any of this.
{ inputs, ... }:
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    let
      pollen = inputs.pollen.packages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      imports = [ inputs.pollen.nixosModules.pollen-login ];

      # Compositor and its portal (nixpkgs module, Pollen's packages)
      programs.umbriel = {
        enable = true;
        package = pollen.umbriel;
        portalPackage = pollen.xdg-desktop-portal-umbriel;
      };

      # The Pollen session starts the shell and the authentication agent.
      services.displayManager.sessionPackages = [ pollen.pollen-session ];
      services.displayManager.defaultSession = "pollen";
      systemd.packages = [ pollen.pollen-session ];

      # Login screen, the only display manager.
      services.displayManager.pollen-login.enable = true;

      xdg.portal.configPackages = [ pollen.pollen-session ];
      xdg.portal.extraPortals = [
        pollen.pollen-desktop
        pollen.luciole # Open/Save dialog
      ];

      xdg.mime.defaultApplications."inode/directory" = "dev.noctalia.luciole.desktop";
      services.gvfs.enable = true; # trash, SFTP/SMB/WebDAV, mounted drives
      services.udisks2.enable = true; # USB drives in Luciole

      # Unlocked at login; the login screen's PAM service follows this.
      services.gnome.gnome-keyring.enable = true;

      fonts = {
        enableDefaultPackages = true;
        packages = with pkgs; [
          noto-fonts
          noto-fonts-color-emoji
          inter
        ];
      };

      environment.systemPackages = [
        pollen.pollen-session
        pollen.pollen-desktop
        pollen.pollen-settings
        pollen.pollen-greeter # lock screen
        pollen.luciole
        pollen.pollen-calc
      ]
      ++ (with pkgs; [
        kitty # Umbriel's default Mod+Return terminal
        gpu-screen-recorder # Pollen's screen recording and Instant Replay
        bibata-cursors
        adwaita-icon-theme
        xdg-utils
        firefox
        moonfin # Jellyfin and Emby client
        pear-desktop # YouTube Music
      ]);

      environment.sessionVariables.NIXOS_OZONE_WL = "1";
    };
}
