# Aspect: cli — the everyday terminal toolkit.
{
  flake.modules.nixos.cli =
    { pkgs, ... }:
    {
      programs.git = {
        enable = true;
        lfs.enable = true;
      };

      environment.systemPackages = with pkgs; [
        gh
        curl
        wget
        bat
        eza
        chezmoi
        claude-code

        # Tidying Nix code. `nix fmt` formats the whole repo.
        nixfmt # formatter
        statix # finds clumsy patterns: `statix check`
        deadnix # finds unused code: `deadnix`
      ];
    };
}
