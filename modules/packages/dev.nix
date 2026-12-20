# Development tools (all terminal-based).
{
  flake.modules.nixos.dev =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        neovim
        claude-code
        git
        gh
        uv
      ];
    };
}
