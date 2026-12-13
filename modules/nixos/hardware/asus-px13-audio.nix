# ProArt PX13 internal audio: an AMD ACP SoundWire card ("amd-soundwire")
# with two TI TAS2783 speaker amps, a Realtek RT721 headset codec and the
# ACP DMIC. alsa-ucm-conf 1.2.16.1 (nixpkgs) has no sof-soundwire/tas2783.conf,
# so the card's UCM fails to load, PipeWire falls back to a dead
# "stereo-fallback" profile and only "Dummy Output" shows up.
#
# Backport upstream's tas2783 support (alsa-ucm-conf 182d012) onto the
# nixpkgs release and point PipeWire/WirePlumber (and CLI tools) at it via
# ALSA_CONFIG_UCM2. Upstream master as a whole can't be used: it has moved
# to UCM Syntax 10, which alsa-lib 1.2.16.1 refuses. Overriding
# alsa-ucm-conf in an overlay would rebuild alsa-lib and everything above
# it; this doesn't.
# Drop this once nixpkgs ships an alsa-ucm-conf release with tas2783.
{
  flake.modules.nixos.asus-px13-audio =
    { pkgs, ... }:
    let
      ucm = pkgs.alsa-ucm-conf.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          # The RT721 headset codec fails runtime-PM resume on kernel 7.3.8
          # ("ASoC error (-61) at snd_soc_pcm_component_pm_runtime_get"), so
          # its PCM never opens; and when one UCM device can't open, PipeWire
          # throws out the whole HiFi profile, speakers included. Skip the
          # `hs:` component until the kernel is fixed: speakers + DMIC work,
          # the 3.5mm jack doesn't. Test: speaker-test -D hw:1,0 -c2 -F S16_LE
          substituteInPlace ucm2/sof-soundwire/sof-soundwire.conf \
            --replace-fail '(''${var:MultiCodecRegex}|rt1318|' '(''${var:MultiCodecRegex}|tas2783|rt1318|' \
            --replace-fail 'Regex " hs:(' 'Regex " hs-disabled:('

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
      systemd.user.services.pipewire.environment = env;
      systemd.user.services.wireplumber.environment = env;
      environment.sessionVariables = env;
    };
}
