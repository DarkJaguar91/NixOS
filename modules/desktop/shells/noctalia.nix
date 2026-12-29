# Noctalia shell (desktop.shell = "noctalia"): bar, launcher, notifications,
# lock screen, as a systemd user service on graphical-session.target (which
# every compositor's session pulls in).
# Settings changed in its UI are written to ~/.local/state/noctalia/settings.toml,
# which is linked into the repo.
{ inputs, ... }:
{
  flake.modules.nixos.desktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ inputs.noctalia.nixosModules.default ];

      options.desktop.shells.noctalia.enable = lib.mkOption {
        type = lib.types.bool;
        readOnly = true;
        default = config.desktop.shell == "noctalia";
        description = "Whether noctalia is this host's shell (set desktop.shell).";
      };

      config = lib.mkIf config.desktop.shells.noctalia.enable {
        programs.noctalia = {
          enable = true;
          systemd.enable = true;
          # upower + power-profiles-daemon for the battery / power widgets
          recommendedServices.enable = true;
        };

        environment.systemPackages = with pkgs; [
          # clipboard history + brightness backends for noctalia widgets
          cliphist
          wl-clipboard
          brightnessctl
          # noctalia's gtk template targets adw-gtk3
          adw-gtk3
          # region selection for the screen recorder plugin
          slurp
          imagemagick
          ffmpeg
          jq
          # video wallpaper plugin (noctalia/mpvpaper): mpv is in apps.nix;
          # socat tracks slideshow state over mpv's JSON IPC
          mpvpaper
          socat
        ];

        # Bar font (font_family in settings.toml). Fetched on its own: nixpkgs
        # only has it inside google-fonts, whose source is the whole collection.
        fonts.packages = [
          (pkgs.runCommand "outfit-font" { } ''
            install -Dm644 ${
              pkgs.fetchurl {
                name = "Outfit.ttf";
                url = "https://raw.githubusercontent.com/google/fonts/c6f965a0afa8fa6ceb9909884fc9a6c035b5a29f/ofl/outfit/Outfit%5Bwght%5D.ttf";
                hash = "sha256-/HKHJz5mkpd24rpU8UT+aZCAvsKfYb9knXDYcUaK6t4=";
              }
            } $out/share/fonts/truetype/Outfit.ttf
          '')
        ];

        # backend for noctalia's screen recorder plugin
        programs.gpu-screen-recorder.enable = true;

        # Qt follows GTK theming, which noctalia drives
        environment.variables.QT_QPA_PLATFORMTHEME = "gtk3";
        programs.dconf.enable = true;

        dots.links.".local/state/noctalia/settings.toml" = "noctalia/settings.toml";
        dots.links.".config/umbriel-shell/keybinds.toml" = "config/umbriel-shell/noctalia.toml";

        # Umbriel colours: noctalia's built-in "umbriel" template edits umbriel's
        # config.toml (shared with the other shells), so it stays off in
        # settings.toml. This user template renders the same colours to
        # ~/.config/umbriel-shell/, where only umbriel-shell/noctalia.toml reads them.
        dots.links.".config/noctalia/umbriel-colors.toml" = "noctalia/umbriel-colors.toml";
        environment.etc."noctalia/umbriel-colors.toml".source =
          "${config.programs.noctalia.package}/share/noctalia/assets/templates/umbriel/umbriel.toml";

        # Wallpaper automation rewrites the wallpaper paths in settings.toml on
        # every rotation. A git clean filter (wired up in .gitattributes) swaps
        # them for a fixed wallpaper when git reads the file, so rotations never
        # show as changes. The live file keeps the current wallpaper.
        # Video wallpapers (mpvpaper plugin) show up as a poster frame under
        # ~/.cache/noctalia/mpvpaper/; those are pinned to the same image.
        programs.git = {
          enable = true;
          config.filter.noctalia-wallpaper = {
            clean = "${pkgs.gnused}/bin/sed -E 's#^( *path = \"[^\"]*/)(Pictures/Wallpapers|\\.cache/noctalia/mpvpaper)/[^\"]*\"#\\1Pictures/Wallpapers/wallhaven-jel1jq.jpg\"#'";
            smudge = "cat";
          };
        };
      };
    };
}
