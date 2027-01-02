# Aspect: pc — what every physical machine with a screen needs: kernel,
# graphics, audio, bluetooth, input, power profiles. Laptops add `laptop` on top.
{
  flake.modules.nixos.pc =
    { pkgs, lib, ... }:
    {
      # Newest kernel: Strix Halo, RDNA4, MT7925 Wi-Fi 7 and the PX13 audio need it.
      boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;

      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };

      # Pollen's power settings talk to these; upower also reports peripheral batteries.
      services.power-profiles-daemon.enable = true;
      services.upower.enable = true;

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

      services.libinput.enable = true;

      environment.systemPackages = with pkgs; [
        alsa-utils
        pavucontrol
      ];
    };
}
