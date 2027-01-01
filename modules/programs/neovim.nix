# Aspect: cli — Neovim and what its plugins need. The Neovim config itself
# (LazyVim) is in chezmoi.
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

      # Mason downloads prebuilt language servers and formatters, which expect a
      # normal Linux loader. nix-ld provides one, so they run unmodified.
      programs.nix-ld.enable = true;

      environment.systemPackages = with pkgs; [
        # Building treesitter parsers and Mason packages
        gcc
        gnumake
        nodejs
        tree-sitter
        wl-clipboard
      ];
    };
}
