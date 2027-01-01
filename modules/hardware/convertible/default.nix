# Aspect: convertible — for laptops whose screen folds round into a tablet.
# In tablet mode the built-in screen rotates with the laptop and the keyboard
# backlight is off. Umbriel itself only handles the lid switch, not this one.
#
# Needs a tablet-mode switch, and a user in the `input` group to read it.
{
  flake.modules.nixos.convertible =
    { pkgs, lib, ... }:
    {
      hardware.sensor.iio.enable = true; # accelerometer
      services.upower.enable = true; # keyboard backlight, without root

      systemd.user.services.tablet-mode = {
        description = "Screen rotation and keyboard backlight for tablet mode";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        unitConfig.ConditionUser = "!@system"; # not for the login screen

        path = [ pkgs.wlr-randr ];
        environment.GI_TYPELIB_PATH = lib.makeSearchPath "lib/girepository-1.0" [
          pkgs.glib.out
          pkgs.gobject-introspection-unwrapped
        ];

        serviceConfig = {
          ExecStart = "${pkgs.python3.withPackages (ps: [ ps.pygobject3 ])}/bin/python3 ${./tablet_mode.py}";
          Restart = "on-failure";
          RestartSec = 2;
        };
      };
    };
}
