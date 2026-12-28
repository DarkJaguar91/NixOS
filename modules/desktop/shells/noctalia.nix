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
          # screen-toolkit plugin: image processing, region/mic recording
          # backend (gpu-screen-recorder covers fullscreen), and ffmpeg for
          # finishing recordings, GIF conversion and thumbnails
          imagemagick
          wl-screenrec
          ffmpeg
          tesseract # OCR for screen-toolkit (all language packs included)
          jq # screen-toolkit image uploads and Google Lens
          # video wallpaper plugin (noctalia/mpvpaper): mpv is in apps.nix;
          # socat tracks slideshow state over mpv's JSON IPC
          mpvpaper
          socat
          # Start/stop toggle for screen-toolkit recording (the plugin has no
          # toggle, and ignores a start while recording). Bound in umbriel.
          (writeShellApplication {
            name = "screen-toolkit-record";
            runtimeInputs = [ procps ];
            text = ''
              # usage: screen-toolkit-record fullscreen|region
              ipc() { noctalia msg plugin alexander/screen-toolkit:service all "$1"; }
              # match the command line: process names are cut to 15 chars,
              # so gpu-screen-recorder shows up as "gpu-screen-reco"
              if pgrep -u "$USER" -f '(^|/)(wl-screenrec|gpu-screen-recorder|wf-recorder)( |$)' >/dev/null; then
                ipc recordStop
              elif [ "''${1:-fullscreen}" = region ]; then
                ipc recordMp4
              else
                ipc recordFullscreenMp4
              fi
            '';
          })
        ];

        # backend for noctalia's screen recorder plugin
        programs.gpu-screen-recorder.enable = true;

        # Qt follows GTK theming, which noctalia drives
        environment.variables.QT_QPA_PLATFORMTHEME = "gtk3";
        programs.dconf.enable = true;

        dots.links.".local/state/noctalia/settings.toml" = "noctalia/settings.toml";
        dots.links.".config/umbriel-shell/keybinds.toml" = "config/umbriel-shell/noctalia.toml";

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
