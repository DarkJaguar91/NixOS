# Aspect: fish — system-level fish + tide.
# Plugins are installed as vendor packages (share/fish/vendor_*), so nothing is
# written into ~/.config/fish. On NixOS chezmoi skips fisher and its copy of Tide,
# but still supplies the prompt settings, so `tide configure` is optional.
{
  flake.modules.nixos.fish =
    { pkgs, ... }:
    let
      # Claude Desktop's sandbox blocks sudo in its built-in terminal. This asks
      # systemd for a shell, or one command, outside it. It is a vendor function
      # because the sandbox also hides /etc/fish, where programs.fish writes.
      unbox = pkgs.writeTextDir "share/fish/vendor_functions.d/unbox.fish" ''
        function unbox --wraps env --description 'Leave the Claude Desktop sandbox: unbox [command]'
            if set -q argv[1]
                systemd-run --user --pty --quiet --collect --same-dir -- $argv
            else
                systemd-run --user --shell --quiet
            end
        end
      '';
    in
    {
      programs.fish.enable = true;

      environment.systemPackages =
        with pkgs.fishPlugins;
        [
          tide
          fzf-fish
          autopair
        ]
        ++ [
          pkgs.fzf
          unbox
        ];

      # Tide needs a Nerd Font for its glyphs.
      fonts.packages = with pkgs; [
        nerd-fonts.jetbrains-mono
        nerd-fonts.symbols-only
      ];
    };
}
