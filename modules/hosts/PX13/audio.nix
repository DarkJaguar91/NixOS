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
{
  flake.modules.nixos.PX13 =
    { pkgs, ... }:
    let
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
      systemd.user.services.pipewire.environment = env;
      systemd.user.services.wireplumber.environment = env;
      environment.sessionVariables = env;
    };
}
