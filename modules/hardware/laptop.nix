# Aspect: laptop — the laptop-only bits on top of `pc`: thunderbolt/USB4,
# backlight, battery tools. Generic for any laptop; model-specific bits live in the host.
{
  flake.modules.nixos.laptop =
    { pkgs, lib, ... }:
    {
      services.thermald.enable = lib.mkForce false; # Intel-only

      services.hardware.bolt.enable = true; # USB4 / Thunderbolt authorisation

      environment.systemPackages = with pkgs; [
        brightnessctl
        powertop
        acpi
      ];
    };
}
