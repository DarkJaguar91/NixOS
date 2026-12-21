# ASUS ProArt PX13 (HN7306EAC) laptop.
{ config, inputs, ... }:

{
  flake.nixosConfigurations.PX13 = inputs.nixpkgs.lib.nixosSystem {
    modules = with config.flake.modules.nixos; [
      base
      owner
      ryoku
      cli
      dev
      fun
      gui
      gaming
      media
      gpu-amd
      disko
      px13
    ];
  };

  flake.modules.nixos.px13 = {
    imports = [ ./_hardware-configuration.nix ];

    networking.hostName = "PX13";

    # WiFi power save adds heavy latency on the MT7925 (mt7925e).
    networking.networkmanager.wifi.powersave = false;

    # Set once at install time; never change it on an existing host.
    system.stateVersion = "26.11";
  };
}
