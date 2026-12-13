# ASUS ROG Flow Z13 (2025), Ryzen AI Max "Strix Halo". ext4 root.
# APU quirks live in hardware/strix-halo.nix; TDP, fans and charge limit in
# hardware/asus-hhd.nix.
{ config, ... }:
{
  flake.modules.nixos."hosts/AsusZ13" =
    { modulesPath, ... }:
    {
      imports =
        (with config.flake.modules.nixos; [
          base
          desktop
          gaming
          printing
          laptop
          amd
          asus-strix-halo
          asus-hhd
          amdgpu-gamemode-perf
          netbird
          asus-copilot-key
          backlight
          touchscreen-outputs
          xr-glasses
          easyeffects
        ])
        ++ [ (modulesPath + "/installer/scan/not-detected.nix") ];

      networking.hostName = "AsusZ13";
      nixpkgs.hostPlatform = "x86_64-linux";

      # screen auto-rotation
      hardware.sensor.iio.enable = true;

      # Hardware config
      boot.initrd.availableKernelModules = [
        "nvme"
        "xhci_pci"
        "thunderbolt"
        "usbhid"
        "usb_storage"
        "sdhci_pci"
      ];

      fileSystems."/" = {
        device = "/dev/disk/by-uuid/832168d0-ddbf-44c7-b1b2-363aaa448bcf";
        fsType = "ext4";
      };
      fileSystems."/boot" = {
        device = "/dev/disk/by-uuid/73C4-099C";
        fsType = "vfat";
        options = [
          "fmask=0077"
          "dmask=0077"
        ];
      };
      swapDevices = [ { device = "/dev/disk/by-uuid/28cfb13e-e947-4cc0-af46-94734cd8c0f2"; } ];

      system.stateVersion = "26.05";
    };
}
