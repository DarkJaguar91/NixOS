# Aspect: base — boot, locale, networking, time. Shared by every host.
{
  flake.modules.nixos.base =
    { pkgs, lib, ... }:
    {
      boot = {
        loader = {
          systemd-boot = {
            enable = true;
            configurationLimit = 15;
            editor = false;
          };
          efi.canTouchEfiVariables = true;
        };
        # (stage-1 is always systemd now, so TPM2 unlock can be added later
        #  with `systemd-cryptenroll` + crypttab options, no rework.)
        tmp.cleanOnBoot = true;
      };

      # Timezone follows you: geoclue (beaconDB) -> automatic-timezoned.
      # time.timeZone must stay unset for this to work.
      services.automatic-timezoned.enable = true;
      services.geoclue2.enable = true;

      i18n.defaultLocale = "en_US.UTF-8";
      console.keyMap = "us";

      networking = {
        networkmanager.enable = true;
        firewall.enable = true;
      };

      services.openssh = {
        enable = lib.mkDefault false;
        settings.PasswordAuthentication = false;
      };

      security.sudo.wheelNeedsPassword = true;

      zramSwap.enable = true;

      environment.systemPackages = with pkgs; [
        pciutils
        usbutils
        lshw
        file
        unzip
        zip
        htop
        btop
        jq
        ripgrep
        fd
        tree
      ];
    };
}
