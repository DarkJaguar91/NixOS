# HolyArrs media manager (movies, shows, subtitles), native, no Docker.
# Runs as `holyarrs` in the shared `media` group; state in /var/lib/holyarrs.
#
# Update: bump `version`, set hash to "", rebuild and paste the hash nix
# reports. The in-app updater can't replace a store binary.
# Restart = always: an in-app restart or backup restore exits (75) and
# expects to be started again.
{
  flake.modules.nixos.server =
    { lib, pkgs, ... }:
    let
      version = "1.3.32";
      holyarrs = pkgs.stdenvNoCC.mkDerivation {
        pname = "holyarrs";
        inherit version;
        # One static Go binary with the web UI built in.
        src = pkgs.fetchurl {
          url = "https://github.com/HolyArrs/HolyArrs/releases/download/${version}/holyarrs_${version}_linux_amd64";
          hash = "sha256-R8P5B8IrDQgGjekLaQ3Ue3wAxA6yie1mCakWXL+1UHY=";
        };
        dontUnpack = true;
        installPhase = "install -Dm755 $src $out/bin/holyarrs";
        meta = {
          homepage = "https://github.com/HolyArrs/HolyArrs";
          license = lib.licenses.agpl3Only;
          sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
          mainProgram = "holyarrs";
        };
      };
    in
    {
      users.groups.media = { };
      users.users.holyarrs = {
        isSystemUser = true;
        group = "media";
        home = "/var/lib/holyarrs";
      };

      systemd.services.holyarrs = {
        description = "HolyArrs media manager";
        wantedBy = [ "multi-user.target" ];
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];
        serviceConfig = {
          User = "holyarrs";
          Group = "media";
          StateDirectory = "holyarrs";
          StateDirectoryMode = "0750";
          UMask = "0002";
          ExecStart = "${lib.getExe holyarrs} -config /var/lib/holyarrs -addr :6262"; # port: hosts/DJServer firewall
          Restart = "always";
          RestartSec = 5;
          # light hardening; media paths stay writable via the group
          NoNewPrivileges = true;
          PrivateTmp = true;
          ProtectSystem = "full";
        };
      };
    };
}
