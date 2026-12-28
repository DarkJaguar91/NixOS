# What a desktop host runs as its session. `desktop` itself is only the
# standard apps and services every desktop wants; the compositor and the shell
# are picked per host:
#
#   desktop.compositor = "umbriel";   # compositors/*.nix
#   desktop.shell = "ariel";          # shells/*.nix (ariel or noctalia)
#
# Each compositor/shell module registers itself by declaring
# desktop.compositors.<name> / desktop.shells.<name>; the choices above are
# enums over whatever is registered, so a typo in a host fails evaluation.
# Modules that depend on a choice test the registered flag, e.g.
#   lib.mkIf config.desktop.compositors.umbriel.enable { ... }
# which also fails evaluation when misspelled (no string comparisons).
#
# Every compositor and shell module is imported on every desktop and applies
# only when chosen.
{
  flake.modules.nixos.desktop =
    { lib, options, ... }:
    {
      options.desktop = {
        compositor = lib.mkOption {
          type = lib.types.enum (lib.attrNames options.desktop.compositors);
          description = "Wayland compositor for this host.";
        };
        shell = lib.mkOption {
          type = lib.types.enum (lib.attrNames options.desktop.shells);
          description = "Desktop shell (bar, launcher, notifications, lock screen) for this host.";
        };
        sessionTarget = lib.mkOption {
          type = lib.types.str;
          description = ''
            systemd user target that is active while the compositor runs. Set
            by the compositor module; services that need a running session
            bind to it.
          '';
        };
      };
    };
}
