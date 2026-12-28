# Desktop: ASRock B650M Pro RS, Ryzen 9 9900X (12C/24T), Radeon RX 9070
# class (RDNA4), 64 GiB RAM.
{ inputs, config, ... }:
{
  flake.nixosConfigurations.DarkJaguar = inputs.nixpkgs.lib.nixosSystem {
    modules = with config.flake.modules.nixos; [
      DarkJaguar
      base
      desktop
      amd-cpu
      amd-gpu
      gaming
      printing3d
    ];
  };

  flake.modules.nixos.DarkJaguar =
    { pkgs, ... }:
    {
      networking.hostName = "DarkJaguar";

      desktop.compositor = "umbriel";
      desktop.shell = "ariel"; # or "noctalia"

      boot.loader.systemd-boot.enable = true;
      boot.loader.systemd-boot.configurationLimit = 10;
      boot.loader.efi.canTouchEfiVariables = true;
      # Latest kernel for RDNA4 amdgpu fixes.
      boot.kernelPackages =
        inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.linuxPackages_latest;

      system.stateVersion = "26.11";
    };
}
