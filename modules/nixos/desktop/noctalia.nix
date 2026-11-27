# Noctalia shell (bar, launcher, notifications, lock screen), latest from its
# flake, running as a systemd user service bound to the umbriel session.
# Its settings file is symlinked into this repo so UI changes land in the
# checkout and sync between hosts; the rest of ~/.local/state/noctalia
# (caches, notification history) stays runtime-only.
{ inputs, ... }:
{
  flake.modules.nixos.desktop =
    { pkgs, lib, ... }:
    {
      imports = [ inputs.noctalia.nixosModules.default ];

      # Upstream adds Before=graphical-session.target for non-default targets,
      # but umbriel-session.target is ordered *after* graphical-session.target
      # (implicit from its BindsTo/Wants), so that forms an ordering cycle and
      # systemd drops noctalia.service at login. After=umbriel-session.target
      # is all the ordering it needs.
      systemd.user.services.noctalia.before = lib.mkForce [ ];

      programs.noctalia = {
        enable = true;
        systemd = {
          enable = true;
          target = "umbriel-session.target";
        };
        # pulls in upower + power-profiles-daemon for the battery/power widgets
        recommendedServices.enable = true;
      };

      environment.systemPackages = with pkgs; [
        # clipboard history + brightness backends for noctalia widgets
        cliphist
        wl-clipboard
        brightnessctl

        # region selection for toggle-screenrecord (umbriel.nix)
        slurp

        # backends for noctalia's mpvpaper plugin (video/gif wallpapers);
        # plugin itself is enabled via Noctalia's Settings UI, not Nix
        mpvpaper
        mpv

        # noctalia's gtk template targets adw-gtk3; breeze fills in icons
        adw-gtk3
        kdePackages.breeze-icons
      ];

      # backend for noctalia's screen recorder (control center)
      programs.gpu-screen-recorder.enable = true;

      # Noctalia's gtk template generates color CSS and sets adw-gtk3-dark via
      # gsettings; a GTK_THEME env var would override all of that, so only the
      # Qt side is pointed at gtk theming here.
      environment.variables.QT_QPA_PLATFORMTHEME = "gtk3";
      programs.dconf.enable = true;

      dots.files.".config/gtk-3.0/settings.ini" = "gtk-3.0/settings.ini";
      dots.files.".local/state/noctalia/settings.toml" = "noctalia/settings.toml";
    };
}
