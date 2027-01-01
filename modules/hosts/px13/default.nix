# Host: px13 — ASUS ProArt PX13 (HN7306EAC), Ryzen AI Max+ 395 / Radeon 8060S.
# A host is just a list of aspects + the bits unique to this machine.
{ inputs, config, ... }:
let
  nixos = config.flake.modules.nixos;
in
{
  flake.nixosConfigurations.px13 = config.flake.lib.mkHost "px13";

  flake.modules.nixos.host-px13 =
    { modulesPath, ... }:
    {
      imports = [
        (modulesPath + "/installer/scan/not-detected.nix")
        # Model profile: amd-pstate, amdgpu, TPM2, iio (tablet rotation),
        # TAS2783 speaker amp firmware/UCM/WirePlumber fixes, kernel >= 7.0 assert.
        inputs.nixos-hardware.nixosModules.asus-proart-px13-hn7306eac
      ]
      ++ (with nixos; [
        base
        firmware
        storage
        pc
        laptop
        convertible
        le-audio
        cli
        fish
        brandon
        desktop
        gaming
        printing-3d
        # secure-boot # create the signing keys first, see README
      ]);

      nixpkgs.hostPlatform = "x86_64-linux";

      # The 80% charge limit is a switch in Noctalia's power tab; UPower remembers
      # it. nixos-hardware's own limiter would undo it (writing 100% by default)
      # at every boot and resume, so turn that off.
      hardware.asus.battery.enableChargeUptoScript = false;
      systemd.services.battery-charge-threshold.enable = false;

      boot.initrd.availableKernelModules = [
        "nvme"
        "xhci_pci"
        "thunderbolt"
        "usbhid"
        "usb_storage"
        "sd_mod"
        "sdhci_pci"
      ];
      boot.kernelModules = [ "kvm-amd" ];

      system.stateVersion = "27.05"; # set at install; don't bump
    };
}
