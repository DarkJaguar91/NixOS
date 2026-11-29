# Kiro Crew gateway as a system service (off by default; a host opts in with
# `local.kirocrew.gateway.enable = true`).
#
# A NixOS take on the unit `kirocrew service install` writes, which cannot work
# here (/etc/systemd/system is read-only). The unit keeps the upstream name
# `kirocrew` so `kirocrew restart`, `kirocrew service status` and `kirocrew
# logs` find it.
#
# The dashboard binds loopback only (port 5476 by default), so nothing opens on
# the network. Reach it over SSH: `ssh -NL 5476:localhost:5476 <host>`, or add
# the host under Settings -> Remote Crew in another Kiro Crew.
#
# First run on a new host: sign in once as the owner (`claude` for the ACP
# backend, and `kirocrew token` for the dashboard token) — the service reads
# the same ~/.kiro and ~/.claude.
{ config, ... }:
let
  inherit (config.flake.meta) owner;
in
{
  flake.modules.nixos.base =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.local.kirocrew.gateway;
      user = owner.username;
      home = config.users.users.${user}.home;
    in
    {
      options.local.kirocrew.gateway = {
        enable = lib.mkEnableOption "the Kiro Crew gateway as a system service";

        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.callPackage ../../../pkgs/kirocrew/package.nix { };
          defaultText = lib.literalExpression "pkgs.callPackage ./pkgs/kirocrew/package.nix { }";
          description = "Kiro Crew package providing the `kirocrew` CLI.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 5476;
          description = "Loopback port the dashboard listens on (KIROCREW_PORT).";
        };
      };

      config = lib.mkIf cfg.enable {
        environment.systemPackages = [
          cfg.package
          pkgs.claude-agent-acp
        ];

        # The gateway parents agent runtimes under the owner's user manager;
        # without linger systemd stops it when the last login ends.
        users.users.${user}.linger = true;

        systemd.services.kirocrew = {
          description = "Kiro Crew gateway (dashboard + Slack + cron)";
          documentation = [ "https://github.com/kirodotdev/KiroCrew" ];
          wantedBy = [ "multi-user.target" ];
          wants = [ "network-online.target" ];
          after = [ "network-online.target" ];
          startLimitBurst = 3;
          startLimitIntervalSec = 300;

          environment = {
            HOME = home;
            USER = user;
            LANG = "C.UTF-8";
            LC_ALL = "C.UTF-8";
            KIROCREW_PORT = toString cfg.port;
            KIROCREW_SERVICE_MANAGED = "1";
            # %U = User='s uid; agents drive `systemctl --user`.
            XDG_RUNTIME_DIR = "/run/user/%U";
            DBUS_SESSION_BUS_ADDRESS = "unix:path=/run/user/%U/bus";
            # Agent shells should see the same tools as a login shell.
            PATH = lib.mkForce (
              lib.concatStringsSep ":" [
                "${home}/.local/bin"
                "/run/wrappers/bin"
                "/etc/profiles/per-user/${user}/bin"
                "/run/current-system/sw/bin"
              ]
            );
          };

          serviceConfig = {
            Type = "simple";
            User = user;
            Group = config.users.users.${user}.group;
            WorkingDirectory = home;
            ExecStart = "${lib.getExe' cfg.package "kirocrew"} gateway --no-open";
            # `always`: the stale-asset watchdog exits 0 and expects a restart.
            Restart = "always";
            RestartSec = 10;
            # 78 = another gateway already holds this home; retrying won't help.
            RestartPreventExitStatus = 78;
            TimeoutStopSec = 20;
            LimitNOFILE = 65536;
            LimitCORE = 0;
          };
        };
      };
    };
}
