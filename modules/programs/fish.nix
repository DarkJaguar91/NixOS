# Aspect: fish — system-level fish + tide.
# Plugins are installed as vendor packages (share/fish/vendor_*), so nothing is
# written into ~/.config/fish. On NixOS chezmoi skips fisher and its copy of Tide,
# but still supplies the prompt settings, so `tide configure` is optional.
{
  flake.modules.nixos.fish =
    { pkgs, ... }:
    {
      programs.fish.enable = true;

      environment.systemPackages =
        with pkgs.fishPlugins;
        [
          tide
          fzf-fish
          autopair
        ]
        ++ [ pkgs.fzf ];

      # Tide needs a Nerd Font for its glyphs.
      fonts.packages = with pkgs; [
        nerd-fonts.jetbrains-mono
        nerd-fonts.symbols-only
      ];
    };
}
