# Noctalia shell (bar, launcher, notifications, lock screen), as a systemd user
# service on graphical-session.target (which umbriel-session.target pulls in).
# Settings changed in its UI are written to ~/.local/state/noctalia/settings.toml,
# which is linked into the repo.
{ inputs, ... }:
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      imports = [ inputs.noctalia.nixosModules.default ];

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
      ];

      # backend for noctalia's screen recorder
      programs.gpu-screen-recorder.enable = true;

      # Qt follows GTK theming, which noctalia drives
      environment.variables.QT_QPA_PLATFORMTHEME = "gtk3";
      programs.dconf.enable = true;

      dots.links.".local/state/noctalia/settings.toml" = "noctalia/settings.toml";

      # Wallpaper automation rewrites the wallpaper paths in settings.toml on
      # every rotation. A git clean filter (wired up in .gitattributes) swaps
      # them for a fixed wallpaper when git reads the file, so rotations never
      # show as changes. The live file keeps the current wallpaper.
      programs.git = {
        enable = true;
        config.filter.noctalia-wallpaper = {
          clean = "${pkgs.gnused}/bin/sed -E 's#^( *path = \"[^\"]*/Pictures/Wallpapers/)[^\"]*\"#\\1wallhaven-jel1jq.jpg\"#'";
          smudge = "cat";
        };
      };
    };
}
