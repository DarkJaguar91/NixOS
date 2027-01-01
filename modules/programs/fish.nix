# Aspect: fish — system-level fish + tide.
# Plugins are installed as vendor packages (share/fish/vendor_*), so nothing is
# written into ~/.config/fish — your chezmoi-managed fish config stays in charge.
# Run `tide configure` once after first login.
{
  flake.modules.nixos.fish =
    { pkgs, ... }:
    {
      programs.fish.enable = true;

      environment.systemPackages = with pkgs.fishPlugins; [
        tide
        fzf-fish
        autopair
      ] ++ [ pkgs.fzf ];

      # Tide needs a Nerd Font for its glyphs.
      fonts.packages = with pkgs; [
        nerd-fonts.jetbrains-mono
        nerd-fonts.symbols-only
      ];
    };
}
