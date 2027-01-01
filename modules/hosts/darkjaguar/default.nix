# Host: darkjaguar — desktop. ASRock B650M Pro RS, Ryzen 9 9900X, Radeon RX 9070 XT
# (RDNA4), 64 GB, RTL8125 2.5GbE, Quectel USB Bluetooth dongle, Schiit Modi 3+ DAC.
# A host is just a list of aspects + the bits unique to this machine.
{ inputs, config, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  flake.nixosConfigurations.darkjaguar = config.flake.lib.mkHost "darkjaguar";

  flake.modules.nixos.host-darkjaguar =
    { modulesPath, ... }:
    {
      imports = [
        (modulesPath + "/installer/scan/not-detected.nix")
      ]
      ++ (with inputs.nixos-hardware.nixosModules; [
        common-pc
        common-pc-ssd
        common-cpu-amd-pstate # amd_pstate=active + microcode
        common-gpu-amd # amdgpu in initrd, 32-bit graphics
      ])
      ++ (with nixos; [
        base
        firmware
        storage
        pc
        cli
        fish
        brandon
        desktop
        gaming
        printing-3d
        # secure-boot # create the signing keys first, see README
      ]);

      nixpkgs.hostPlatform = "x86_64-linux";

      boot.initrd.availableKernelModules = [
        "nvme"
        "xhci_pci"
        "xhci_pci_prom21" # B650 chipset USB
        "ahci"
        "usbhid"
        "usb_storage"
        "sd_mod"
      ];
      boot.kernelModules = [ "kvm-amd" ];

      # The 2 TB Samsung 990 EVO keeps its existing btrfs ("storage"); disko
      # doesn't touch it. nofail so a missing/dead disk can't block boot.
      fileSystems."/mnt/storage" = {
        device = "/dev/disk/by-uuid/c6ad7265-5c71-4fe1-85a9-4e5e77282909";
        fsType = "btrfs";
        options = [
          "compress=zstd:1"
          "noatime"
          "nofail"
        ];
      };
      services.btrfs.autoScrub.fileSystems = [ "/mnt/storage" ];

      system.stateVersion = "27.05"; # set at install; don't bump
    };
}
