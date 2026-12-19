# Window blur costs GPU time on every frame that changes behind a blurred
# window. Turn it off at runtime while on battery and back on with AC
# (`umbriel config set` changes the running session only, not the files).
# Umbriel only (desktop.compositor).
{
  flake.modules.nixos.PX13 =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      blurOnAc = pkgs.writeShellApplication {
        name = "umbriel-blur-on-ac";
        runtimeInputs = [ pkgs.upower ];
        text = ''
          # the wall charger is the supply of type Mains (AC0 here)
          ac=""
          for s in /sys/class/power_supply/*; do
            [ "$(cat "$s/type")" = Mains ] && ac=$s && break
          done
          last=""
          apply() {
            if [ -n "$ac" ] && [ "$(cat "$ac/online")" = 1 ]; then want=true; else want=false; fi
            [ "$want" = "$last" ] && return
            if /run/current-system/sw/bin/umbriel config set appearance.blur.enabled "$want"; then
              last=$want
            fi
          }
          apply
          upower --monitor | while read -r _; do apply; done
        '';
      };
    in
    lib.mkIf config.desktop.compositors.umbriel.enable {
      systemd.user.services.umbriel-blur-on-ac = {
        description = "Window blur only on AC power";
        partOf = [ "umbriel-session.target" ];
        after = [ "umbriel-session.target" ];
        wantedBy = [ "umbriel-session.target" ];
        serviceConfig = {
          ExecStart = lib.getExe blurOnAc;
          Restart = "on-failure";
          RestartSec = 2;
        };
      };
    };
}
