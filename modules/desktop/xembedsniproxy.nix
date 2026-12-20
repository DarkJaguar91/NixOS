# Show legacy X11 (XEmbed) tray icons in the Ryoku tray, which only speaks
# StatusNotifierItem. Package source is pinned; see _xembedsniproxy-package.nix.
{
  flake.modules.nixos.gui =
    { pkgs, ... }:
    let
      xembedsniproxy = pkgs.kdePackages.callPackage ./_xembedsniproxy-package.nix { };
    in
    {
      environment.systemPackages = [ xembedsniproxy ];

      systemd.user.services.xembedsniproxy = {
        description = "Proxy legacy XEmbed tray icons to StatusNotifierItem";
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        wantedBy = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = "${xembedsniproxy}/bin/xembedsniproxy";
          Restart = "on-failure";
          RestartSec = 2;
          Slice = "background.slice";
        };
      };
    };
}
