# Time zone, locale and keyboard layout.
{
  flake.modules.nixos.base = {
    time.timeZone = "America/Vancouver";
    i18n.defaultLocale = "en_US.UTF-8";

    services.xserver.xkb = {
      layout = "us";
      variant = "";
    };
  };
}
