# EasyEffects DSP on top of pipewire. Presets live in dotfiles/easyeffects
# (linked to ~/.local/share/easyeffects, so presets saved from the GUI land in
# the repo) and are swapped per output by autoload:
#   PX13 speakers   -> "PX13 Speakers" (EQ + bass enhancer + limiter)
#   PX13 headphones -> "Aria 2" (AutoEq for the Moondrop Aria 2)
#   Z13 entries are kept for that machine.
# Autoload keys on the PipeWire sink name plus port, so each machine needs its
# own autoload/output entry (sink names: `wpctl inspect <id>`).
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.easyeffects ];

      dots.links.".local/share/easyeffects" = "easyeffects";

      systemd.user.services.easyeffects = {
        description = "EasyEffects audio processing";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [
          "graphical-session.target"
          "pipewire.service"
        ];
        serviceConfig = {
          ExecStart = "${pkgs.easyeffects}/bin/easyeffects --service-mode --hide-window";
          Restart = "on-failure";
        };
      };
    };
}
