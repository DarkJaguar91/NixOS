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
        laptop
        cli
        fish
        brandon
        desktop
      ]);

      nixpkgs.hostPlatform = "x86_64-linux";

      # Battery charge cap (nixos-hardware asus/battery.nix, applied at boot).
      # `charge-upto 100` for a full charge before a trip; reverts on reboot.
      hardware.asus.battery.chargeUpto = 80;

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
