{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      hardware.enableRedistributableFirmware = true;

      services.fwupd.enable = true; # LVFS firmware updates
      services.fstrim.enable = true;
      services.smartd = {
        enable = true;
        autodetect = true;
      };

      environment.systemPackages = with pkgs; [
        htop
        wget
        psmisc # killall
      ];
    };
}
