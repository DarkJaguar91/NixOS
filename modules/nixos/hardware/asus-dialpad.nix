# ASUS DialPad: the virtual dial on the touchpad of the ProArt PX13 (and
# P16 / Zenbook Pro 14). Hold a finger on the touchpad's top-right corner
# for ~1 s to turn the dial on, then circle inside it. Hold the corner again
# to turn it off; it also switches off after 2 min idle.
#
# What turning does is our own layout, asus-dialpad-layout.py (installed as
# layouts/px13.py): scroll; Ctrl = zoom, Shift = volume, Alt = brightness.
# Edit it and `nh os switch`.
#
# Driver: asus-linux-drivers/asus-dialpad-driver (tack pin, upstream NixOS
# module + overlay). It runs as a systemd user service and reads the
# touchpad's evdev node (input group), types through uinput (uinput group)
# and talks to the touchpad firmware over hidraw, or i2c as a fallback (i2c
# group). The PX13's touchpad (ASCF1A03 2808:0357) has upstream's proartp16
# dial geometry, which px13.py copies.
#
# patches/asus-dialpad-driver.patch:
# - umbriel isn't GNOME/KDE/X11, so the driver's own ways of muting the
#   pointer while the dial is in use (gsettings, qdbus, xinput) do nothing.
#   The patch grabs the touchpad's evdev node for the length of each dial
#   touch instead, so the cursor holds still under any compositor.
# - Upstream only watches a modifier if its entry also sends a key, so
#   command-only entries (volume, brightness) never matched.
#
# Per-app shortcuts need the focused window, which the driver only knows how
# to ask KDE/GNOME/niri/sway/Hyprland for; here the layout's default
# ("none") shortcuts apply everywhere.
#
# Settings (enabled, activation_time, default_treshold, ...) live in
# ~/.config/asus-dialpad-driver/dialpad_dev, written on first start and
# re-read live by the driver.
{ inputs, config, ... }:
let
  inherit (config.flake.meta) owner;
in
{
  flake.modules.nixos.asus-dialpad =
    { pkgs, lib, ... }:
    {
      imports = [ "${inputs.asus-dialpad-driver}/nix/module.nix" ];

      nixpkgs.overlays = [
        (import "${inputs.asus-dialpad-driver}/nix/overlay/default.nix")
        (final: prev: {
          asus-dialpad-driver = prev.asus-dialpad-driver.overrideAttrs (old: {
            # dialpad.py has CRLF line endings; normalise before patching.
            postPatch = (old.postPatch or "") + ''
              sed -i 's/\r$//' dialpad.py
              patch -p1 < ${../../../patches/asus-dialpad-driver.patch}
            '';
            # Upstream's installPhase doesn't run the postInstall hook.
            installPhase = old.installPhase + ''
              install -Dm644 ${./asus-dialpad-layout.py} \
                $out/share/asus-dialpad-driver/layouts/px13.py
            '';
          });
        })
      ];

      hardware.asus-dialpad-driver = {
        enable = true;
        layout = "px13";
        sessionTypes = [ "wayland" ];
        # Upstream's default hardcodes DISPLAY/WAYLAND_DISPLAY/... for uid
        # 1000; the user manager already has them (the session imports them).
        environment.LOG = "INFO";
      };

      systemd.user.services.asus-dialpad-driver = {
        after = [ "graphical-session.target" ];
        # Upstream adds qt6 qttools (qdbus, for KDE only). px13.py's volume
        # and brightness steps run wpctl and brightnessctl.
        path = lib.mkForce (
          with pkgs;
          [
            i2c-tools
            wireplumber
            brightnessctl
          ]
        );
      };

      users.users.${owner.username}.extraGroups = [
        "input"
        "uinput"
        "i2c"
      ];

      # Firmware commands (show/lock the dial) go over the touchpad's hidraw
      # node first; it's root-only by default.
      services.udev.extraRules = ''
        KERNEL=="hidraw*", SUBSYSTEM=="hidraw", KERNELS=="0018:2808:0357.*", GROUP="input", MODE="0660"
      '';
    };
}
