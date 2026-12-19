# noctalia-greeter (on greetd) as the login screen, with the noctalia shell.
# Starts the host's compositor session by default.
{ config, inputs, ... }:
let
  inherit (config.meta) owner;
in
{
  flake.modules.nixos.desktop =
    { config, lib, ... }:
    {
      imports = [ inputs.noctalia-greeter.nixosModules.default ];

      config = lib.mkIf config.desktop.shells.noctalia.enable {
        services.displayManager.noctalia-greeter = {
          enable = true;
          # let noctalia sync wallpaper / palette to the greeter without a polkit prompt
          passwordless-sync-users = [ owner.username ];
          settings = {
            session.default = config.desktop.compositor;
            appearance.scheme = "Synced";
            cursor = {
              theme = "breeze_cursors";
              size = 24;
            };
            keyboard.layout = "us";
          };
        };

        users.users.greeter = {
          isSystemUser = true;
          group = "greeter";
        };
        users.groups.greeter = { };
      };
    };
}
