# Ryoku/Umbriel dotfiles.
#
# umbriel/user.toml is ours alone (Ryoku seeds it once and never rewrites it), so
# it is symlinked into the repo with `dots`. So is kitty/user.conf: Ryoku's
# read-only kitty.conf includes it last for user overrides.
#
# ~/.config/ryoku is the Hub's live state. The Hub saves by writing a new file
# and renaming it over the old one, which would replace a symlink, and `dots`
# would then put the repo copy back over Hub changes at the next boot. So those
# files stay real files, and two commands copy them to and from the repo:
#   ryoku-backup   ~/.config/ryoku -> dotfiles/ryoku (then commit)
#   ryoku-restore  dotfiles/ryoku -> ~/.config/ryoku (on a fresh host, before
#                  logging in to the desktop, or with --force)
{ config, ... }:
let
  inherit (config.flake.meta) owner repoPath;
in
{
  flake.modules.nixos.ryoku =
    { lib, pkgs, ... }:
    let
      settingsDir = "${owner.home}/.config/ryoku";
      backupDir = "${repoPath}/dotfiles/ryoku";

      # Settings the Hub owns. Lock files and empty scratch dirs are left out.
      entries = [
        "brand.json"
        "desktop.json"
        "fastfetch.json"
        "hub.toml"
        "hypridle.conf"
        "launcher.json"
        "lighting.json"
        "matugen.json"
        "power.json"
        "power-profile.json"
        "ryogami.json"
        "ryoshot.json"
        "shell.json"
        "stage.json"
        "theme.json"
        "visualizer.json"
        "widgets.json"
        "stage"
        "user_edits"
      ];

      preamble = ''
        settings=${lib.escapeShellArg settingsDir}
        backup=${lib.escapeShellArg backupDir}
        entries=(${lib.escapeShellArgs entries})

        if [[ $(id -un) != ${lib.escapeShellArg owner.username} ]]; then
          echo "run this as ${owner.username}, not $(id -un)" >&2
          exit 1
        fi

        force=false
        [[ ''${1-} == --force ]] && force=true
      '';

      ryoku-backup = pkgs.writeShellApplication {
        name = "ryoku-backup";
        runtimeInputs = with pkgs; [ coreutils git gnugrep ];
        text = preamble + ''
          # The repo is public: refuse anything that looks like a filled-in
          # credential (the Stage AI and account sections can hold API keys).
          pattern='"[A-Za-z_]*([Aa]pi[_-]?[Kk]ey|[Tt]oken|[Ss]ecret|[Pp]assword)"[[:space:]]*:[[:space:]]*"[^"]{8,}"'
          # Keys that match by name but hold no secret (a command to run).
          allowed='^"(changePassword)"'
          hits=()
          for e in "''${entries[@]}"; do
            [[ -e $settings/$e ]] || continue
            while IFS= read -r -d "" f; do
              if grep -oE "$pattern" "$f" | grep -qvE "$allowed"; then hits+=("$f"); fi
            done < <(find "$settings/$e" -type f -print0)
          done
          if (( ''${#hits[@]} )) && ! $force; then
            printf 'possible credentials in:\n' >&2
            printf '  %s\n' "''${hits[@]}" >&2
            echo "not backing up to a public repo; check them, or rerun with --force" >&2
            exit 1
          fi

          mkdir -p "$backup"
          for e in "''${entries[@]}"; do
            rm -rf "''${backup:?}/$e"
            [[ -e $settings/$e ]] && cp -a "$settings/$e" "$backup/$e"
          done

          echo "backed up to $backup"
          git -C ${lib.escapeShellArg repoPath} status --short -- dotfiles/ryoku
        '';
      };

      ryoku-restore = pkgs.writeShellApplication {
        name = "ryoku-restore";
        runtimeInputs = with pkgs; [ coreutils procps ];
        text = preamble + ''
          [[ -d $backup ]] || { echo "no backup at $backup" >&2; exit 1; }

          # The running shell and Hub would write their in-memory state back
          # over the restored files.
          if pgrep -u "$(id -u)" -f ryoku-shell >/dev/null && ! $force; then
            echo "Ryoku is running; restore from a TTY before logging in, or pass --force and log out right after" >&2
            exit 1
          fi

          mkdir -p "$settings"
          for e in "''${entries[@]}"; do
            [[ -e $backup/$e ]] || continue
            rm -rf "''${settings:?}/$e"
            cp -a "$backup/$e" "$settings/$e"
          done
          echo "restored $settings from $backup"
        '';
      };
    in
    {
      dots.files.".config/umbriel/user.toml" = "umbriel/user.toml";
      dots.files.".config/kitty/user.conf" = "kitty/user.conf";

      environment.systemPackages = [
        ryoku-backup
        ryoku-restore
      ];
    };
}
