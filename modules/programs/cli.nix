# Aspect: cli — the everyday terminal toolkit.
{
  flake.modules.nixos.cli =
    { pkgs, ... }:
    {
      programs.neovim = {
        enable = true;
        defaultEditor = true;
        viAlias = true;
        vimAlias = true;
      };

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
        # neovim plugin toolchain (treesitter/mason/telescope expect these)
        gcc
        gnumake
        nodejs
        tree-sitter
        wl-clipboard
      ];
    };
}
