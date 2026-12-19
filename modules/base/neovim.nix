# Neovim with a vendored LazyVim (dotfiles/config/nvim, linked to
# ~/.config/nvim). Plugins and language servers are managed by lazy.nvim and
# mason at runtime; this provides the toolchain they expect to find.
{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      programs.neovim = {
        enable = true;
        defaultEditor = true; # EDITOR=nvim
        viAlias = true;
        vimAlias = true;
      };

      environment.systemPackages = with pkgs; [
        # lazy.nvim / treesitter / mason build and runtime deps
        gcc
        gnumake
        nodejs
        unzip
        lazygit

        # search tooling LazyVim assumes
        ripgrep
        fd

        # nix language support
        nil
        nixd
        nixfmt
        # `treefmt` in the repo root formats every .nix file (pins excluded)
        (nixfmt-tree.override { settings.global.excludes = [ ".tack/*" ]; })
      ];

      # mason downloads generic-linux LSP binaries; nix-ld lets them run
      programs.nix-ld.enable = true;

      dots.links.".config/nvim" = "config/nvim";
    };
}
