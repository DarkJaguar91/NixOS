# EasyEffects DSP on top of pipewire. Presets live in dotfiles/easyeffects
# and are swapped per output port by autoload: an AutoEq correction for the
# Moondrop Aria 2 on the Z13's headphone jack, and EQ + bass enhancer +
# limiter for the built-in speakers ("Z13 Speakers"; "PX13 Speakers" starts as
# a copy of it). Autoload keys on the PipeWire sink name plus port, so each
# machine needs its own autoload/output entry. Presets saved from the GUI land
# in the repo.
{
  flake.modules.nixos.easyeffects =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.easyeffects ];

      dots.directories.".local/share/easyeffects" = "easyeffects";

      systemd.user.services.easyeffects = {
        description = "EasyEffects audio processing";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.easyeffects}/bin/easyeffects --service-mode --hide-window";
          Restart = "on-failure";
        };
      };
    };
}
