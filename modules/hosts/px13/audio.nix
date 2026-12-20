# PX13 speaker fix (TAS2783 amps + rt721 jack codec on AMD SoundWire).
{
  flake.modules.nixos.px13 =
    { pkgs, ... }:
    let
      # alsa-ucm-conf 1.2.16.1 has no TAS2783 speaker config, so UCM fails to load
      # for the ProArt PX13's amd-soundwire card and PipeWire only offers a dummy
      # output. Backport the upstream fixes until nixpkgs ships a newer release.
      #
      # alsa-lib links alsa-ucm-conf in at build time, so instead of overriding it
      # globally (mass rebuild) we point ALSA at a patched copy via ALSA_CONFIG_UCM2.
      ucmConf = pkgs.alsa-ucm-conf.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [
          # ucm2: sof-soundwire: Add tas2783 support
          (pkgs.fetchpatch {
            url = "https://github.com/alsa-project/alsa-ucm-conf/commit/182d0122a7d98cfa5f2d42d3cb8e9e1b8697b69a.patch";
            hash = "sha256-jSInezg/0WsYqMtghtUcc7eBMjiJS1tZHHhvLeiYIFk=";
          })
          # Add LED support for tas2783
          (pkgs.fetchpatch {
            url = "https://github.com/alsa-project/alsa-ucm-conf/commit/de80a2ff3fc6ec675fa89cfc68b1d049b06e9ee0.patch";
            hash = "sha256-MUd6tLJ14UdFHAvXgU3baJX9VcrFDceEFEd2lYycd7E=";
          })
        ];
      });
      ucm2 = "${ucmConf}/share/alsa/ucm2";
    in
    {
      environment.sessionVariables.ALSA_CONFIG_UCM2 = ucm2;
      systemd.user.services.pipewire.environment.ALSA_CONFIG_UCM2 = ucm2;
      systemd.user.services.wireplumber.environment.ALSA_CONFIG_UCM2 = ucm2;

      # On 7.3 the rt721 jack codec never comes back from runtime suspend
      # (regcache_sync -> -ENODATA). Its PCMs then fail to open, and PipeWire drops
      # the whole HiFi profile, speakers included. Keep it from suspending at all.
      # Remove once rt721 runtime resume works upstream.
      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="soundwire", KERNEL=="sdw:*:025d:0721:*", ATTR{power/control}="on"
      '';
    };
}
