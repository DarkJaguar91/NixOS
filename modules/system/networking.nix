# Network and Bluetooth.
{
  flake.modules.nixos.base = {
    networking.networkmanager.enable = true;

    hardware.bluetooth.enable = true;
  };
}
