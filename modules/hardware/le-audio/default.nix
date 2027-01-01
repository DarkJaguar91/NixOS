# Aspect: le-audio — Bluetooth LE Audio (LC3), on top of the laptop aspect.
# Needs an adapter with LE Audio (CIS) support. Set up for Moondrop EVO 2 buds
# in LE mode, which need the BlueZ patches below to show up and play.
{
  flake.modules.nixos.le-audio =
    { pkgs, ... }:
    {
      hardware.bluetooth = {
        # LE Audio is still opt-in: BlueZ hides its LE Audio endpoints and the
        # kernel keeps ISO sockets off unless both of these are set.
        settings.General = {
          Experimental = true;
          KernelExperimental = "6fbaf188-05e0-496a-9885-d6ddfdb4e03e"; # ISO sockets
        };

        package = pkgs.bluez.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [
            # The buds announce an ATT MTU of 103 but send bigger replies. BlueZ
            # truncates those, so discovery fails and no audio device appears.
            # Still unfixed upstream as of 2027-01.
            ./oversized-att-pdu.patch

            # These two are in BlueZ 5.88; drop them once nixpkgs has it.
            # Streams were torn down if the buds reported "streaming" first.
            (pkgs.fetchpatch2 {
              name = "bluez-bap-reattach-same-fd.patch";
              url = "https://github.com/bluez/bluez/commit/7f826d003ee7bc07698ddecf804697d55e7b9c86.patch?full_index=1";
              hash = "sha256-J2GFQTgLFgNZVrsPK3e36OatQy7e7drv00Y3xK44c6U=";
            })
            # Streams could stall when restarted right after stopping.
            (pkgs.fetchpatch2 {
              name = "bluez-bap-recreate-io-after-early-enable.patch";
              url = "https://github.com/bluez/bluez/commit/47f783ff5ba40135feb2fb1a68dcd1a8f457df04.patch?full_index=1";
              hash = "sha256-XYzTWTEX/3mURC7/buJamf3wvu5qbXh+wBrhYZbh+S8=";
            })
          ];
        });
      };
    };
}
