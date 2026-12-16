# Internal audio: AMD ACP SoundWire card with two TI TAS2783 speaker amps, a
# Realtek RT721 headset codec and the ACP DMIC. alsa-ucm-conf 1.2.16.1 has no
# sof-soundwire/tas2783.conf, so the card's UCM fails to load and only
# "Dummy Output" shows up.
#
# Backport upstream's tas2783 support (alsa-ucm-conf 182d012) onto the nixpkgs
# release and point PipeWire/WirePlumber (and CLI tools) at it via
# ALSA_CONFIG_UCM2. Overriding alsa-ucm-conf in an overlay would rebuild
# alsa-lib and everything above it; this doesn't.
#
# Drop the UCM override once nixpkgs ships an alsa-ucm-conf release with
# tas2783 (the --replace-fail pattern breaks the build when it changes, as a
# reminder).
#
# Headset jack: the RT721 codec fails runtime-PM resume on 7.3.x ("ASoC error
# (-61) at snd_soc_pcm_component_pm_runtime_get"): regcache_sync() replays
# register defaults the codec rejects, and since 7.3 that error is propagated.
# One failing UCM device makes PipeWire drop the whole HiFi profile, speakers
# included. Fixed upstream in 7.4-rc1 by e32773a86100 ("ASoC: rt721: Remove
# invalid register defaults"); below is that commit rebased onto 7.3 (same
# five lines removed, context differs), applied only to 7.3.x kernels.
# Applying it means building the kernel locally.
{
  flake.modules.nixos.PX13 =
    { config, lib, pkgs, ... }:
    let
      rt721Fix = pkgs.writeText "rt721-remove-invalid-register-defaults.patch" ''
          --- a/sound/soc/codecs/rt721-sdca-sdw.c
          +++ b/sound/soc/codecs/rt721-sdca-sdw.c
          @@ -73,7 +73,6 @@
           	case 0x2000026:
           	case 0x200002c:
           	case 0x200003c:
          -	case 0x2000046:
           	case 0x5810000:
           	case 0x5810036:
           	case 0x5810037:
          @@ -146,7 +145,6 @@
           	case 0x2000026:
           	case 0x200002c:
           	case 0x2000030:
          -	case 0x2000046:
           	case 0x2000067:
           	case 0x2000084:
           	case 0x2000086:
          --- a/sound/soc/codecs/rt721-sdca-sdw.h
          +++ b/sound/soc/codecs/rt721-sdca-sdw.h
          @@ -64,8 +64,6 @@
           	{ SDW_SDCA_CTL(FUNC_NUM_AMP, RT721_SDCA_ENT_USER_FU06,
           		RT721_SDCA_CTL_FU_MUTE, CH_R), 0x01 },
           	{ SDW_SDCA_CTL(FUNC_NUM_AMP, RT721_SDCA_ENT_PDE23,
          -		RT721_SDCA_CTL_REQ_POWER_STATE, 0), 0x03 },
          -	{ SDW_SDCA_CTL(FUNC_NUM_AMP, RT721_SDCA_ENT_PDE23,
           		RT721_SDCA_CTL_FU_MUTE, CH_01), 0x01 },
           	{ SDW_SDCA_CTL(FUNC_NUM_AMP, RT721_SDCA_ENT_PDE23,
           		RT721_SDCA_CTL_FU_MUTE, CH_02), 0x01 },
          @@ -86,12 +84,10 @@
           	{ 0x2000003, 0x0000 },
           	{ 0x2000013, 0x8001 },
           	{ 0x200003c, 0x0000 },
          -	{ 0x2000046, 0x3400 },
           	{ 0x5f00044, 0x6040 },
           	{ 0x5f00045, 0x3333 },
           	{ 0x5f00048, 0x0000 },
           	{ 0x6100005, 0x0005 },
          -	{ 0x6100006, 0x0000 },
           	{ 0x610000d, 0x0051 },
           	{ 0x6100010, 0x0180 },
           	{ 0x6100011, 0x0000 },
        '';

      ucm = pkgs.alsa-ucm-conf.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace ucm2/sof-soundwire/sof-soundwire.conf \
            --replace-fail '(''${var:MultiCodecRegex}|rt1318|' '(''${var:MultiCodecRegex}|tas2783|rt1318|'

          mkdir -p ucm2/codecs/tas2783
          cat > ucm2/codecs/tas2783/init.conf <<'EOF'
          BootSequence [
          	cset "name='Left Spk' on"
          	cset "name='Right Spk' on"
          	cset "name='Left Spk2' on"
          	cset "name='Right Spk2' on"
          ]
          EOF

          cat > ucm2/sof-soundwire/tas2783.conf <<'EOF'
          SectionDevice."Speaker" {
          	Comment "Speaker"
          	EnableSequence [
          		cset "name='Left Spk Switch' on"
          		cset "name='Right Spk Switch' on"
          		cset "name='Left Spk2 Switch' on"
          		cset "name='Right Spk2 Switch' on"
          	]
          	DisableSequence [
          		cset "name='Left Spk Switch' off"
          		cset "name='Right Spk Switch' off"
          		cset "name='Left Spk2 Switch' off"
          		cset "name='Right Spk2 Switch' off"
          	]
          	Value {
          		PlaybackPriority 100
          		PlaybackPCM "hw:''${CardId},2"
          	}
          }
          EOF
        '';
      });
      env.ALSA_CONFIG_UCM2 = "${ucm}/share/alsa/ucm2";
    in
    {
      boot.kernelPatches = lib.optional (lib.versions.majorMinor config.boot.kernelPackages.kernel.version == "7.3") {
        name = "rt721-remove-invalid-register-defaults";
        patch = rt721Fix;
      };

      systemd.user.services.pipewire.environment = env;
      systemd.user.services.wireplumber.environment = env;
      environment.sessionVariables = env;
    };
}
