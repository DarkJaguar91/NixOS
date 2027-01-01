# Aspect: laptop — power, bluetooth, audio, thunderbolt/USB4, graphics.
# Generic for any laptop; model-specific bits live in the host.
{
  flake.modules.nixos.laptop =
    { pkgs, lib, ... }:
    {
      # Newest kernel: Strix Halo, MT7925 Wi-Fi 7 and the PX13 audio need it.
      boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;

      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };

      services.power-profiles-daemon.enable = true;
      services.upower.enable = true;
      services.thermald.enable = lib.mkForce false; # Intel-only

      hardware.bluetooth = {
        enable = true;
        powerOnBoot = true;
      };

      security.rtkit.enable = true;
      services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
        wireplumber.enable = true;
      };

      services.hardware.bolt.enable = true; # USB4 / Thunderbolt authorisation
      services.libinput.enable = true;

      environment.systemPackages = with pkgs; [
        brightnessctl
        powertop
        acpi
        alsa-utils
        pavucontrol
      ];
    };
}
