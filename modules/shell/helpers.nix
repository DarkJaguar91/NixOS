# rebuild / update / clean helpers for fish and zsh.
# nixos-rebuild picks nixosConfigurations.<hostname>, so these work on every host.
# /etc/nixos links to the repo in the owner's home (meta.nix): edit and update the
# lock as the user, and only use sudo for the switch.
{
  flake.modules.nixos.base = {
    programs.fish.shellFunctions = {
      rebuild = {
        body = ''
          sudo nixos-rebuild switch --flake /etc/nixos
        '';
      };

      update = {
        body = ''
          nix flake update --flake /etc/nixos
          sudo nixos-rebuild switch --flake /etc/nixos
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
          sudo nixos-rebuild switch --flake /etc/nixos
        }

        update() {
          nix flake update --flake /etc/nixos
          sudo nixos-rebuild switch --flake /etc/nixos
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
