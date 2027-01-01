# Aspect: firmware — linux-firmware, microcode, fwupd (BIOS/EC/SSD updates via LVFS).
{
  flake.modules.nixos.firmware =
    { pkgs, ... }:
    {
      hardware.enableAllFirmware = true; # redistributable + unfree blobs
      hardware.cpu.amd.updateMicrocode = true;

      services.fwupd.enable = true; # `fwupdmgr refresh && fwupdmgr update`

      environment.systemPackages = [ pkgs.fwupd ];
    };
}
