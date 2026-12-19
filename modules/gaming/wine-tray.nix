# Wine tray icons: with no X11 (XEmbed) system tray, Wine shows each game's
# tray icon as a tiny untitled window. Two parts hide them:
#   - a window rule (dotfiles/config/umbriel/window-rules.toml) makes untitled
#     steam_app_* windows fully transparent. Appearance rules re-apply live, so
#     it catches Wine's late window setup; a real game window that is briefly
#     untitled reappears as soon as its title arrives.
#   - this service watches umbriel's window events and moves those windows
#     (untitled steam_app_* at most 200x64, so never a real game window) into
#     the bottom-right corner, so the invisible strip stays out of the way.
#     It targets windows by id (`--window`) and never changes focus: moving a
#     focused window races with Wine handing focus to the game's main window.
# Clicking the very bottom-right corner hits the icon (e.g. to restore a
# launcher that minimized to the tray). Umbriel only (desktop.compositor).
{
  flake.modules.nixos.gaming =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      parker = pkgs.writeShellApplication {
        name = "wine-tray-parker";
        runtimeInputs = [ pkgs.jq ];
        text = ''
          umbriel=/run/current-system/sw/bin/umbriel
          declare -A moved=()
          "$umbriel" subscribe windows | while read -r line; do
            while read -r id; do
              [ -z "$id" ] && continue
              [ -n "''${moved[$id]:-}" ] && continue
              if "$umbriel" msg window-move-to bottom_right 0 0 --window "$id"; then
                moved[$id]=1
              fi
            done < <(jq -r '.data[]
              | select((.app_id // "" | test("^steam_app_[0-9]+$"))
                       and (.title // "") == "" and .floating
                       and .w <= 200 and .h <= 64)
              | .id' <<<"$line")
          done
        '';
      };
    in
    # `or`: gaming may land on a host without the desktop module
    lib.mkIf (config.desktop.compositors.umbriel.enable or false) {
      systemd.user.services.wine-tray-parker = {
        description = "Move Wine tray-icon windows out of the way";
        partOf = [ "umbriel-session.target" ];
        after = [ "umbriel-session.target" ];
        wantedBy = [ "umbriel-session.target" ];
        serviceConfig = {
          ExecStart = lib.getExe parker;
          Restart = "always";
          RestartSec = 2;
        };
      };
    };
}
