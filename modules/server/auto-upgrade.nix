# Applies whatever has been pushed, nightly: fast-forwards the checkout at
# meta.repoPath (whatever branch is checked out) and switches to it. Pins only
# move when an updated .tack/pins.lock.json is pushed, so test locally, push,
# and the server picks it up overnight. Kernel updates wait for a reboot.
#
# git runs as the owner, with their remote and credentials. A dirty or
# diverged checkout is never built: the run fails instead, so it shows up in
# `systemctl --failed` rather than skipping quietly night after night.
{ config, ... }:
let
  inherit (config.meta) owner repoPath;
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
            runuser -u ${owner.username} -- env HOME=${owner.home} git -C "$repo" "$@"
          }

          if [ -n "$(repo_git status --porcelain)" ]; then
            echo "$repo has uncommitted changes; not upgrading" >&2
            exit 1
          fi
          if ! repo_git pull --ff-only; then
            echo "$repo can't fast-forward; not upgrading" >&2
            exit 1
          fi

          # flakes: tack evaluates its pins with fetchTree (see base/system/rebuild.nix)
          ${config.system.build.nixos-rebuild}/bin/nixos-rebuild switch \
            --option extra-experimental-features flakes \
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
