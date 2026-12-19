# Yazi (terminal file manager) as the default for folders, opened in kitty.
# ripdrag gives it drag-and-drop: select files, Alt+D, drag them out of the
# small window into another app.
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        # Plain package, not programs.yazi: that wrapper pins YAZI_CONFIG_HOME
        # to a store path and ignores ~/.config/yazi.
        pkgs.yazi
        pkgs.ripdrag

        # yazi's own .desktop is Terminal=true and leaves the terminal choice
        # to whatever opens it; this one launches kitty explicitly.
        (pkgs.makeDesktopItem {
          name = "yazi-kitty";
          desktopName = "Yazi";
          icon = "yazi";
          exec = "kitty --class yazi yazi %f";
          mimeTypes = [ "inode/directory" ];
          noDisplay = true;
        })
      ];

      dots.links.".config/yazi" = "config/yazi";

      xdg.mime.defaultApplications."inode/directory" = [
        "yazi-kitty.desktop"
        "dev.noctalia.luciole.desktop"
      ];
    };
}
