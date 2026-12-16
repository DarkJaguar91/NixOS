# Window blur costs GPU time on every frame that changes behind a blurred
# window. Turn it off at runtime while on battery and back on with AC
# (`umbriel config set` changes the running session only, not the files).
{
  flake.modules.nixos.PX13 =
    { lib, pkgs, ... }:
    let
      blurOnAc = pkgs.writeShellApplication {
        name = "umbriel-blur-on-ac";
        runtimeInputs = [ pkgs.upower ];
        text = ''
          last=""
          apply() {
            if [ "$(cat /sys/class/power_supply/AC0/online)" = 1 ]; then want=true; else want=false; fi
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
    {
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
