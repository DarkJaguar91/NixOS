# Aspect: desktop — Umbriel compositor + Noctalia shell + Noctalia greeter.
# Only hosts that import `desktop` get any of this.
{ inputs, ... }:
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      imports = [
        inputs.umbriel.nixosModules.default
        inputs.noctalia.nixosModules.default
        inputs.luciole.nixosModules.default
      ];

      # File manager: Luciole, as default for folders and as the Open/Save
      # dialog. Umbriel's portals.conf already prefers `luciole;gtk` for
      # FileChooser, so registering the backend is all it needs.
      programs.luciole.enable = true;
      xdg.portal.extraPortals = [
        inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
      xdg.mime.defaultApplications."inode/directory" = "dev.noctalia.luciole.desktop";
      services.gvfs.enable = true; # trash, SFTP/SMB/WebDAV, mounted drives

      # Compositor (registers the Umbriel session + xdg-desktop-portal-umbriel)
      programs.umbriel.enable = true;

      # Shell — started by systemd once the graphical session is up.
      programs.noctalia = {
        enable = true;
        package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
        systemd.enable = true;
        recommendedServices.enable = true; # NM, bluetooth, upower, power profiles
      };

      # Greeter — nixpkgs module (the upstream noctalia-greeter repo is archived).
      # This is the only display manager; it lists Umbriel from sessionPackages.
      services.displayManager.noctalia-greeter = {
        enable = true;
        settings.keyboard.layout = "us";
        cursorTheme = {
          package = pkgs.bibata-cursors;
          name = "Bibata-Modern-Ice";
        };
      };

      services.gnome.gnome-keyring.enable = true;
      security.pam.services.greetd.enableGnomeKeyring = true;

      fonts = {
        enableDefaultPackages = true;
        packages = with pkgs; [
          noto-fonts
          noto-fonts-color-emoji
          inter
        ];
      };

      environment.systemPackages = with pkgs; [
        kitty # Umbriel's default Mod+Return terminal
        bibata-cursors
        adwaita-icon-theme
        xdg-utils
        firefox
        mangohud # game performance overlay
      ];

      environment.sessionVariables.NIXOS_OZONE_WL = "1";
    };
}
