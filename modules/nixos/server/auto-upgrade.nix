# Applies whatever has been pushed, daily: fast-forwards the repo checkout at
# meta.repoPath (whatever branch is checked out there) and switches to it.
# Pins only move when someone pushes an updated .tack/pins.lock.json, so
# builds stay reproducible — test locally, push, and the server picks it up
# overnight. Only the server gets this: an unattended `switch` on a desktop
# mid-session (or mid-game) is rude.
#
# The checkout must exist on the host and belong to the owner; git runs as the
# owner, so it uses their remote and credentials. A dirty or diverged
# checkout skips the run (logged), so local edits are never built unattended.
# Kernel/bootloader updates take effect on the next manual reboot.
{ config, ... }:
let
  inherit (config.flake.meta) owner repoPath;
in
{
  flake.modules.nixos.server =
    { config, pkgs, ... }:
    {
      systemd.services.repo-upgrade = {
        description = "Pull ${repoPath} and switch to it";
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];
        # Don't restart or stop this unit while it is switching the system.
        restartIfChanged = false;
        unitConfig.X-StopOnRemoval = false;
        serviceConfig.Type = "oneshot";

        path = [
          pkgs.coreutils
          pkgs.gitMinimal
          pkgs.util-linux # runuser
          config.nix.package.out
          config.programs.ssh.package
        ];

        script = ''
          repo=${repoPath}
          repo_git() {
            runuser -u ${owner.username} -- \
              env HOME=${config.users.users.${owner.username}.home} git -C "$repo" "$@"
          }

          if [ -n "$(repo_git status --porcelain)" ]; then
            echo "$repo has uncommitted changes; skipping upgrade"
            exit 0
          fi
          if ! repo_git pull --ff-only; then
            echo "$repo can't fast-forward; skipping upgrade"
            exit 0
          fi

          ${config.system.build.nixos-rebuild}/bin/nixos-rebuild switch \
            -f "$repo" -A nixosConfigurations.${config.networking.hostName}
        '';
      };

      systemd.timers.repo-upgrade = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "04:30";
          RandomizedDelaySec = "30min";
          Persistent = true;
        };
      };
    };
}
