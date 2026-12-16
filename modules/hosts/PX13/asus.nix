# ASUS platform: asusd drives the keyboard backlight, platform profiles
# (firmware quiet/balanced/performance + fan curves) and battery charge limit.
#   asusctl -n / -p              keyboard brightness next / previous
#   asusctl battery limit 80     charge limit (asusd persists and re-applies it)
# rog-control-center is the GUI. Don't also use GNOME's "Preserve Battery
# Health" toggle: two owners for the charge threshold fight each other.
{
  flake.modules.nixos.PX13 = {
    services.asusd.enable = true;
    programs.rog-control-center.enable = true;
  };
}
