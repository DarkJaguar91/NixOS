# HolyArrs as a native systemd service (no Docker). Off by default; a host
# opts in with `local.holyarrs.enable = true`.
#
# Runs as its own `holyarrs` user in the `media` group (shared with
# sonarr/radarr), state in /var/lib/holyarrs. Port 6262 is not opened here;
# add it to the host's per-interface firewall like the other *arr ports.
#
# Restart = always: an in-app restart or a backup restore exits (75) and
# expects to be started again. The in-app updater can't replace a Nix store
# binary; update with pkgs/holyarrs/update.sh instead.
{
  flake.modules.nixos.server =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.local.holyarrs;
    in
    {
      options.local.holyarrs = {
        enable = lib.mkEnableOption "HolyArrs media manager";

        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.callPackage ../../../pkgs/holyarrs/package.nix { };
          defaultText = lib.literalExpression "pkgs.callPackage ./pkgs/holyarrs/package.nix { }";
          description = "HolyArrs package.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 6262;
          description = "Port the web UI listens on.";
        };

        group = lib.mkOption {
          type = lib.types.str;
          default = "media";
          description = "Group the service runs as; needs read/write on media and downloads.";
        };
      };

      config = lib.mkIf cfg.enable {
        users.users.holyarrs = {
          isSystemUser = true;
          inherit (cfg) group;
          home = "/var/lib/holyarrs";
        };
        users.groups.${cfg.group} = { };

        systemd.services.holyarrs = {
          description = "HolyArrs media manager";
          wantedBy = [ "multi-user.target" ];
          wants = [ "network-online.target" ];
          after = [ "network-online.target" ];

          serviceConfig = {
            Type = "simple";
            User = "holyarrs";
            Group = cfg.group;
            StateDirectory = "holyarrs";
            StateDirectoryMode = "0750";
            UMask = "0002";
            ExecStart = "${lib.getExe cfg.package} -config /var/lib/holyarrs -addr :${toString cfg.port}";
            Restart = "always";
            RestartSec = 5;
            # light hardening; media paths stay writable via the group
            NoNewPrivileges = true;
            PrivateTmp = true;
            ProtectSystem = "full";
          };
        };
      };
    };
}
