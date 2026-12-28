# Asus ProArt PX13 (HN7306EAC): Ryzen AI Max+ 395 "Strix Halo" / Radeon 8060S,
# 128 GiB unified memory, 2880x1800 OLED touchscreen + stylus on a 360° hinge,
# MediaTek MT7925 Wi-Fi 7 / BT.
{ inputs, config, ... }:
{
  flake.nixosConfigurations.PX13 = inputs.nixpkgs.lib.nixosSystem {
    modules = with config.flake.modules.nixos; [
      PX13
      base
      desktop
      amd-cpu
      amd-gpu
      gaming
      printing3d
      comfyui
    ];
  };

  flake.modules.nixos.PX13 =
    { pkgs, ... }:
    {
      networking.hostName = "PX13";

      desktop.compositor = "umbriel";
      desktop.shell = "ariel"; # or "noctalia"

      boot.loader.systemd-boot.enable = true;
      boot.loader.systemd-boot.configurationLimit = 10; # locally built kernels add up on /boot
      boot.loader.efi.canTouchEfiVariables = true;
      # Latest kernel for MT7925 Wi-Fi, Strix Halo amdgpu and SoundWire audio fixes.
      boot.kernelPackages =
        inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.linuxPackages_latest;

      # WiFi power save adds heavy latency on the MT7925 (mt7925e).
      networking.networkmanager.wifi.powersave = false;

      system.stateVersion = "26.11"; # Don't change: tied to the original install.
    };
}
