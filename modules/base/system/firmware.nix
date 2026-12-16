{
  flake.modules.nixos.base = {
    hardware.enableRedistributableFirmware = true;
    services.fwupd.enable = true; # `fwupdmgr update` for BIOS/device firmware via LVFS
  };
}
