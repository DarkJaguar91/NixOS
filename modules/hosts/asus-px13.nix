# ASUS ProArt PX13 GoPro Edition (HN7306EAC): Ryzen AI Max+ 395 "Strix
# Halo", 13.3" 2880x1800 OLED touchscreen + stylus on a 360-degree hinge,
# MediaTek MT7925 Wi-Fi 7. btrfs root.
# APU quirks live in hardware/strix-halo.nix; rotation and the on-screen
# keyboard in hardware/convertible.nix.
# Power: Handheld Daemon doesn't know this model (no ASUS adjustor entry, so
# it falls back to raw SMU writes and never offers power profiles). Instead
# power-profiles-daemon drives platform_profile, i.e. ASUS's own firmware
# quiet/balanced/performance limits (PL1 35-85 W) and fan curves, and
# laptop/power.nix holds the 80% charge limit.
{ config, ... }:
{
  flake.modules.nixos."hosts/AsusPX13" =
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
          asus-px13-audio
          asus-dialpad
          amdgpu-gamemode-perf
          convertible
          netbird
          backlight
          easyeffects
          local-llm
        ])
        ++ [ (modulesPath + "/installer/scan/not-detected.nix") ];

      networking.hostName = "AsusPX13";
      nixpkgs.hostPlatform = "x86_64-linux";

      services.power-profiles-daemon.enable = true;

      # 128 GiB unified memory. Keep the BIOS VRAM carve-out at its 512 MiB
      # minimum and let the iGPU borrow system RAM through GTT instead, up to
      # 96 GiB (the kernel default is half of RAM), so at least 32 GiB always
      # stays with the CPU. GTT is dynamic: unused GPU memory is still the
      # CPU's. 96 GiB / 4 KiB pages = 25165824.
      boot.kernelParams = [
        "ttm.pages_limit=25165824"
        "ttm.page_pool_size=25165824"
      ];

      # Hardware config
      boot.initrd.availableKernelModules = [
        "nvme"
        "xhci_pci"
        "thunderbolt"
        "usb_storage"
        "sd_mod"
        "sdhci_pci"
      ];

      # One btrfs partition: root on the default subvolume, /home and /nix
      # as subvolumes. No swap.
      fileSystems."/" = {
        device = "/dev/disk/by-uuid/9b9ae98a-4c07-4fed-b60b-4bff5efb8574";
        fsType = "btrfs";
      };
      fileSystems."/home" = {
        device = "/dev/disk/by-uuid/9b9ae98a-4c07-4fed-b60b-4bff5efb8574";
        fsType = "btrfs";
        options = [ "subvol=home" ];
      };
      fileSystems."/nix" = {
        device = "/dev/disk/by-uuid/9b9ae98a-4c07-4fed-b60b-4bff5efb8574";
        fsType = "btrfs";
        options = [ "subvol=nix" ];
      };
      fileSystems."/boot" = {
        device = "/dev/disk/by-uuid/CECE-0772";
        fsType = "vfat";
        options = [
          "fmask=0077"
          "dmask=0077"
        ];
      };
      swapDevices = [ ];

      services.btrfs.autoScrub.enable = true;

      system.stateVersion = "26.05";
    };
}
