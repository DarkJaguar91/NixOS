# fish as the owner's login shell, with the Tide prompt. config.fish aliases
# ls/cat to eza/bat and hooks in zoxide and fzf, so those come along.
# Linked file by file (not all of ~/.config/fish) so fish_variables, where
# Tide keeps its style, stays out of the repo.
{ config, ... }:
{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      programs.fish.enable = true;
      users.users.${config.meta.owner.username}.shell = pkgs.fish;

      environment.systemPackages = with pkgs; [
        fishPlugins.tide
        eza
        bat
        btop
        zoxide
        fzf
      ];

      dots.links = {
        ".config/fish/config.fish" = "fish/config.fish";
        ".config/fish/conf.d/local-bin.fish" = "fish/conf.d/local-bin.fish";
        ".config/fish/conf.d/wrappers.fish" = "fish/conf.d/wrappers.fish";
        ".config/fish/functions/y.fish" = "fish/functions/y.fish";
      };
    };
}
