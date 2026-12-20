# Ryoku's ryoku-power re-runs itself as root with `pkexec /usr/bin/ryoku-power`,
# an Arch path the NixOS package never rewrites, so every privileged write
# (battery charge limit, PCIe ASPM) fails with "No such file or directory".
#
# Put a root-owned wrapper at that path. pkexec resets PATH to
# /usr/sbin:/usr/bin:/sbin:/bin, which is nearly empty on NixOS, so the wrapper
# restores the system PATH before running the packaged helper. The polkit rule
# mirrors the one Ryoku ships for its store path (wheel, local, active session).
#
# Remove once Ryoku substitutes PRIVILEGED_HELPER in its ryoku-helpers package.
{
  flake.modules.nixos.ryoku =
    { config, lib, pkgs, ... }:
    let
      helpers = lib.findFirst (p: lib.getName p == "ryoku-helpers") null config.environment.systemPackages;
      wrapper = pkgs.writeShellScript "ryoku-power-privileged" ''
        export PATH=/run/wrappers/bin:/run/current-system/sw/bin
        exec ${helpers}/bin/ryoku-power "$@"
      '';
    in
    {
      assertions = [
        {
          assertion = helpers != null;
          message = "ryoku-power-fix: ryoku-helpers is no longer in systemPackages; revisit this workaround.";
        }
      ];

      systemd.tmpfiles.rules = [ "L+ /usr/bin/ryoku-power - - - - ${wrapper}" ];

      security.polkit.extraConfig = ''
        polkit.addRule(function (action, subject) {
            var program = action.lookup("program");
            if (action.id === "org.freedesktop.policykit.exec" &&
                (program === "/usr/bin/ryoku-power" || program === "${wrapper}") &&
                subject.local &&
                subject.active &&
                subject.isInGroup("wheel")) {
                return polkit.Result.YES;
            }
        });
      '';
    };
}
