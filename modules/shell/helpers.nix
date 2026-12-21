# rebuild / update / clean helpers for fish and zsh.
# Each host's helpers name its own nixosConfigurations.<hostName> explicitly, so
# they build the right host even if the running hostname differs.
# /etc/nixos links to the repo in the owner's home (meta.nix): edit and update the
# lock as the user, and only use sudo for the switch.
{
  flake.modules.nixos.base =
    { config, ... }:
    let
      target = "/etc/nixos#${config.networking.hostName}";
    in
    {
      programs.fish.shellFunctions = {
        rebuild = {
          body = ''
            sudo nixos-rebuild switch --flake ${target}
          '';
        };

        # Activates on the next boot; use for kernel or bootloader changes.
        rebuild-boot = {
          body = ''
            sudo nixos-rebuild boot --flake ${target}
          '';
        };

        update = {
          body = ''
            nix flake update --flake /etc/nixos
            sudo nixos-rebuild switch --flake ${target}
          '';
        };

        clean = {
          body = ''
            sudo nix-collect-garbage -d
          '';
        };

        nixos = {
          body = ''
            cd /etc/nixos
          '';
        };

        configuration = {
          body = ''
            nvim /etc/nixos/modules
          '';
        };

        flake = {
          body = ''
            nvim /etc/nixos/flake.nix
          '';
        };

        pkgs = {
          body = ''
            nvim /etc/nixos/modules/packages
          '';
        };
      };

      programs.zsh = {
        interactiveShellInit = ''
          rebuild() {
            sudo nixos-rebuild switch --flake ${target}
          }

          rebuild-boot() {
            sudo nixos-rebuild boot --flake ${target}
          }

          update() {
            nix flake update --flake /etc/nixos
            sudo nixos-rebuild switch --flake ${target}
          }

          clean() {
            sudo nix-collect-garbage -d
          }

          nixos() {
            cd /etc/nixos
          }

          configuration() {
            nvim /etc/nixos/modules
          }

          flake() {
            nvim /etc/nixos/flake.nix
          }

          pkgs() {
            nvim /etc/nixos/modules/packages
          }
        '';
      };
    };
}
