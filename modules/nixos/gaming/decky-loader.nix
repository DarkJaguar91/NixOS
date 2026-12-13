{ config, inputs, ... }:
let
  inherit (config.flake) meta;
in
{
  flake.modules.nixos.gaming =
    { pkgs, ... }:
    {
      imports = [
        inputs.jovian.nixosModules.default
      ];

      # jovian.overlays.default (providing pkgs.decky-loader) is applied in
      # ./jovian-steamos.nix, which jovian.steam also needs.
      jovian.decky-loader.enable = true;

      # Defaults to a synthetic "decky" system user (home /var/lib/decky-loader).
      # Plugins that assume `~` is the real desktop user's home (e.g.
      # decky-lsfg-vk, which writes its Vulkan layer/config/launch script to
      # `~/.local` and `~/.config` and tells you to add `~/lsfg %command%` to
      # Steam launch options) then install into the wrong home entirely.
      jovian.decky-loader.user = meta.owner.username;

      # Binaries plugins shell out to, added to the service's PATH.
      # Decky-Framegen bundles OptiScaler as a .7z and unpacks it into
      # ~/fgmod by calling `7z` (provided by p7zip, not _7zz's `7zz`).
      jovian.decky-loader.extraPackages = [ pkgs.p7zip ];

      # Steam's CEF overlay needs remote debugging enabled or Decky can't
      # attach to inject its UI: https://github.com/Jovian-Experiments/Jovian-NixOS/issues/460
      # Targets the real Steam data dir directly: systemd-tmpfiles refuses to
      # traverse the ~/.steam/steam symlink ("unsafe path transition").
      # Each directory is listed so none is created root-owned.
      systemd.tmpfiles.rules = [
        "d /home/${meta.owner.username}/.local 0755 ${meta.owner.username} users -"
        "d /home/${meta.owner.username}/.local/share 0755 ${meta.owner.username} users -"
        "d /home/${meta.owner.username}/.local/share/Steam 0755 ${meta.owner.username} users -"
        "f /home/${meta.owner.username}/.local/share/Steam/.cef-enable-remote-debugging 0644 ${meta.owner.username} users -"
      ];
    };
}
