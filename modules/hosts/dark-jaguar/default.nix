# DarkJaguar desktop: ASRock B650M Pro RS, Ryzen 9 9900X, Radeon RX 9070
# class (RDNA4).
{ config, inputs, ... }:

{
  flake.nixosConfigurations.DarkJaguar = inputs.nixpkgs.lib.nixosSystem {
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
      dark-jaguar
    ];
  };

  flake.modules.nixos.dark-jaguar = {
    imports = [ ./_hardware-configuration.nix ];

    networking.hostName = "DarkJaguar";

    # 2 TB NVMe for games and bulk data (mounted by _hardware-configuration.nix).
    # nofail: still boot if it dies. Deliberately not in disko.nix, so a
    # reinstall never touches it.
    fileSystems."/storage" =
    { 
      device = "/dev/disk/by-uuid/c6ad7265-5c71-4fe1-85a9-4e5e77282909";
      fsType = "btrfs";
      options = [
        "compress=zstd"
        "noatime"
        "nofail"
      ];
    };


    # Set once at install time; never change it on an existing host.
    system.stateVersion = "26.11";
  };
}
