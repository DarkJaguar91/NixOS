# Netbird mesh VPN client.
{
  flake.modules.nixos.netbird =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      services.netbird.enable = true;
      # tray UI only makes sense on graphical hosts; servers get the CLI alone
      # (xserver.enable is false on the Wayland-only desktops, so test for any
      # graphical session instead)
      environment.systemPackages = lib.optional config.services.graphical-desktop.enable pkgs.netbird-ui;
    };
}
