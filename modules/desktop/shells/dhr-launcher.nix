# dhr-launcher: app launcher drawn as a tree of letters (Quickshell), running
# next to the noctalia shell in its colours. Opened by tapping Mod, bound in
# dotfiles/config/umbriel-shell/noctalia.toml.
# Source: dotfiles/config/quickshell/dhr-launcher (live-reloaded).
{
  flake.modules.nixos.desktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.desktop.shells.noctalia.enable {
        environment.systemPackages = [
          pkgs.quickshell # also the toggle keybind's `quickshell ipc`
          pkgs.python3 # icon lookup script
        ];
        fonts.packages = [ pkgs.material-symbols ];

        systemd.user.services.dhr-launcher = {
          description = "dhr-launcher (trie app launcher)";
          partOf = [ config.desktop.sessionTarget ];
          after = [
            config.desktop.sessionTarget
            "noctalia.service"
          ];
          wantedBy = [ config.desktop.sessionTarget ];
          # Keep the session's PATH: apps are started from here.
          environment.PATH = lib.mkForce null;
          serviceConfig = {
            ExecStart = "${lib.getExe pkgs.quickshell} -c dhr-launcher";
            Restart = "on-failure";
            RestartSec = 1;
            # Apps it opened stay up when it restarts.
            KillMode = "process";
          };
        };

        dots.links.".config/quickshell/dhr-launcher" = "config/quickshell/dhr-launcher";
        dots.links.".config/noctalia/dhr-launcher.toml" = "noctalia/dhr-launcher.toml";
      };
    };
}
