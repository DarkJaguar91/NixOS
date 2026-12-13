# Handheld Daemon for TDP, fan and battery charge limit on ASUS devices it
# knows (its adjustor matches DMI product names: the Ally family and the
# "ROG Flow Z13 GZ302"). Anything else falls back to raw SMU writes and never
# starts the power-profiles emulation, so don't import this on unlisted
# models (the ProArt PX13 is one: it uses power-profiles-daemon instead).
{ config, ... }:
let
  inherit (config.flake.meta) owner;
in
{
  flake.modules.nixos.asus-hhd =
    { pkgs, ... }:
    {
      # Also owns the battery charge limit (hhd-ui -> Battery Settings),
      # which writes BAT0's charge_control_end_threshold.
      services.handheld-daemon = {
        enable = true;
        user = owner.username;
        adjustor.enable = true;
      };
      environment.systemPackages = [ pkgs.handheld-daemon-ui ];

      # hhd emulates power-profiles-daemon (so noctalia's and Steam's power
      # profile switches drive TDP); the real daemon would fight it.
      # noctalia's recommendedServices enables PPD by default.
      services.power-profiles-daemon.enable = false;

      # The emulation runs as a child: `python -m adjustor.drivers.gpu.ppd`.
      # nixpkgs' wrapper only puts hhd's modules on sys.path inside the main
      # process, so that child dies with "No module named 'adjustor'"; hand
      # it the same path explicitly.
      systemd.services.handheld-daemon.environment.PYTHONPATH =
        let
          py = pkgs.python3;
          hhd = pkgs.handheld-daemon;
        in
        "${hhd}/${py.sitePackages}:${py.pkgs.makePythonPath hhd.dependencies}";

      # ...and let it own PPD's bus names: the system bus denies ownership
      # unless a policy allows it, and with the real daemon disabled nothing
      # does. Policy files only, so D-Bus can't activate the real PPD.
      services.dbus.packages = [
        (pkgs.runCommand "hhd-ppd-dbus-policy" { } ''
          mkdir -p $out/share/dbus-1
          cp -r ${pkgs.power-profiles-daemon}/share/dbus-1/system.d $out/share/dbus-1/
        '')
      ];
    };
}
