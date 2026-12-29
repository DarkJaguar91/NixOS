# ariel shell (desktop.shell = "ariel"): Brandon's own bar, control center,
# launcher, OSD, wallpaper and lock screen, from github:DarkJaguar91/ariel.
# Runs as a systemd user service on the compositor's session target.
# Config: dotfiles/config/ariel (live-reloaded).
{ inputs, ... }:
{
  flake.modules.nixos.desktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      ariel = inputs.ariel.packages.${pkgs.stdenv.hostPlatform.system}.default;
    in
    {
      options.desktop.shells.ariel.enable = lib.mkOption {
        type = lib.types.bool;
        readOnly = true;
        default = config.desktop.shell == "ariel";
        description = "Whether ariel is this host's shell (set desktop.shell).";
      };

      config = lib.mkIf config.desktop.shells.ariel.enable {
        environment.systemPackages = [
          ariel # also `ariel msg …` for keybinds (brings its own mpvpaper)
          pkgs.mpv # for playing videos
          pkgs.adw-gtk3 # GTK 3 theme that takes ariel's wallpaper colours
        ];

        # Qt apps take ariel's wallpaper colours through qt5ct and qt6ct
        # (this name covers both).
        qt = {
          enable = true;
          platformTheme = "qt5ct";
        };
        programs.dconf.enable = true; # where the GTK theme is chosen

        systemd.user.services.ariel = {
          description = "ariel shell";
          partOf = [ config.desktop.sessionTarget ];
          after = [ config.desktop.sessionTarget ];
          wantedBy = [ config.desktop.sessionTarget ];
          serviceConfig = {
            ExecStart = lib.getExe ariel;
            Restart = "on-failure";
            RestartSec = 1;
          };
        };

        # Lock screen password check (ariel uses the "ariel" service when it exists).
        security.pam.services.ariel = { };

        # Battery widget + battery tab, and the power-profile toggle.
        services.upower.enable = true;
        services.power-profiles-daemon.enable = true;

        # Login screen: ReGreet (GTK4, on greetd in cage), in ariel's colours.
        # It runs as the greeter user, who can't read ~/Pictures, so no
        # wallpaper yet; a store-path image could go in settings.background.
        services.displayManager.regreet = {
          enable = true;
          font = {
            package = pkgs.nerd-fonts.ubuntu;
            name = "Ubuntu Nerd Font";
            size = 14;
          };
          cursorTheme = {
            package = pkgs.kdePackages.breeze;
            name = "breeze_cursors";
          };
          settings.GTK.application_prefer_dark_theme = true;
          # ariel's default palette (config.example.toml)
          extraCss = ''
            window, .background { background-color: #1a1b26; color: #c0caf5; }
            entry, button, combobox { background-color: #292e42; color: #c0caf5; border-radius: 8px; }
            button.suggested-action { background-color: #7aa2f7; color: #1a1b26; }
            .error { color: #f7768e; }
          '';
        };

        dots.links.".config/ariel" = "config/ariel";
        dots.links.".config/umbriel-shell/keybinds.toml" = "config/umbriel-shell/ariel.toml";
      };
    };
}
