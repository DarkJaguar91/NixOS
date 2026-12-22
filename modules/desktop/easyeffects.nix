# EasyEffects DSP on top of PipeWire. Presets live in dotfiles/easyeffects
# (linked to ~/.local/share/easyeffects, so presets saved from the GUI land in
# the repo) and are swapped per output by autoload:
#   PX13 speakers   -> "PX13 Speakers" (EQ + bass enhancer + limiter)
#   PX13 headphones -> "Aria 2" (AutoEq for the Moondrop Aria 2)
#   Schiit Modi 3+  -> "HD 6XX" (AutoEq oratory1990 for the Sennheiser HD 6XX,
#                      bass shelf cut to +4 dB; feeds a Darkvoice OTL tube amp)
# Autoload keys on the PipeWire sink name plus port, so each machine needs its
# own autoload/output entry (sink names: `wpctl inspect <id>`).
#
# Built from Ryoku's Qt package set: the qt6ct theme plugin Ryoku ships only
# loads into apps linked against the exact same Qt, so the host nixpkgs build
# silently skips it and comes up light.
{ inputs, ... }:

{
  flake.modules.nixos.gui =
    { pkgs, ... }:
    let
      easyeffects =
        inputs.ryoku.inputs.ryokuHyperion.inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.easyeffects;
    in
    {
      environment.systemPackages = [ easyeffects ];

      dots.directories.".local/share/easyeffects" = "easyeffects";

      systemd.user.services.easyeffects = {
        description = "EasyEffects audio processing";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [
          "graphical-session.target"
          "pipewire.service"
        ];
        # Ryoku only exports the qt6ct theme from its Hyprland env, and nixpkgs
        # Qt finds plugins via PATH, which a user service lacks.
        environment = {
          QT_QPA_PLATFORMTHEME = "qt6ct";
          QT_PLUGIN_PATH = "/run/current-system/sw/lib/qt-6/plugins";
        };
        serviceConfig = {
          ExecStart = "${easyeffects}/bin/easyeffects --service-mode --hide-window";
          Restart = "on-failure";
        };
      };
    };
}
