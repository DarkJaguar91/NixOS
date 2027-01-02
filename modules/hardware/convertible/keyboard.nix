# Aspect: convertible — what the on-screen keyboard needs. The keyboard itself is
# a Quickshell config in chezmoi (~/.config/quickshell/tablet-keyboard), like
# Canopy. Here are the helper it types with, and the service that runs it.
{ inputs, ... }:
{
  flake.modules.nixos.convertible =
    { pkgs, ... }:
    let
      python = pkgs.python3.withPackages (ps: [ ps.pywayland ]);

      # Pollen carries both protocol files, so they always match the compositor.
      protocols =
        pkgs.runCommand "keyboard-protocols"
          {
            nativeBuildInputs = [
              python
              pkgs.pkg-config
            ];
          }
          ''
            mkdir -p $out/keyboard_protocols
            python3 -m pywayland.scanner -o $out/keyboard_protocols -i \
              ${pkgs.wayland-scanner}/share/wayland/wayland.xml \
              ${pkgs.wayland-protocols}/share/wayland-protocols/unstable/text-input/text-input-unstable-v3.xml \
              ${inputs.pollen}/umbriel/protocols/input-method-unstable-v2.xml \
              ${inputs.pollen}/protocols/wayland/virtual-keyboard-unstable-v1.xml
            touch $out/keyboard_protocols/__init__.py
          '';

      keymap = pkgs.runCommand "us.xkb" { nativeBuildInputs = [ pkgs.libxkbcommon ]; } ''
        xkbcli compile-keymap --include ${pkgs.xkeyboard_config}/share/X11/xkb --layout us > $out
      '';

      keyboard-input = pkgs.writeShellScriptBin "keyboard-input" ''
        export PYTHONPATH=${protocols} KEYBOARD_KEYMAP=${keymap}
        exec ${python}/bin/python3 ${./keyboard_input.py}
      '';
    in
    {
      # No wantedBy: the tablet-mode service starts and stops it.
      systemd.user.services.tablet-keyboard = {
        description = "On-screen keyboard for tablet mode";
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        unitConfig.ConditionPathExists = "%h/.config/quickshell/tablet-keyboard/shell.qml";
        path = [ keyboard-input ];
        serviceConfig = {
          ExecStart = "${pkgs.quickshell}/bin/quickshell -c tablet-keyboard";
          Restart = "on-failure";
          RestartSec = 2;
        };
      };
    };
}
