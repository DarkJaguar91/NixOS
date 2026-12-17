# Dotfiles without home-manager: symlinks from $HOME into this repo's
# dotfiles/ directory. Links point at the checkout, not the nix store, so
# edits apply live; only adding or removing a link needs a rebuild.
#
#   dotfiles/config/<name>  is linked to ~/.config/<name> automatically.
#   Anything else:  dots.links.".bashrc" = "bashrc";   (home-relative = dotfiles-relative)
#
# Linking runs as a oneshot service (as the user, after /home is mounted) on
# boot and whenever the link set changes on switch. It:
#   - moves anything already at a target aside to <target>.dots-backup-<time>
#     (also catches apps that replaced a link with a real file)
#   - deletes those backups after dots.backupRetentionDays (only ones it made)
#   - removes links that are no longer declared, if they still point into the repo
#
# `dots-status` shows the state of every link and any backups still kept.
#
# Which entries get auto-linked is read from the checkout being evaluated,
# but links point at dots.root (meta.repoPath). Building from another
# checkout warns, since the two can disagree.
{ config, self, ... }:
let
  inherit (config) meta;
  # Read at eval time to discover auto-linked entries.
  repoConfigDir = "${self.outPath}/dotfiles/config";
in
{
  flake.modules.nixos.base =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dots;
      user = config.users.users.${cfg.user};

      manifest = pkgs.writeText "dots-manifest" (
        lib.concatStrings (lib.mapAttrsToList (target: source: "${target}\t${source}\n") cfg.links)
      );

      vars = ''
        root=${lib.escapeShellArg cfg.root}
        home=${lib.escapeShellArg user.home}
        manifest=${manifest}
        state="$home/.local/state/dots"
      '';

      sync = pkgs.writeShellApplication {
        name = "dots-sync";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.gnugrep
        ];
        text = vars + ''
          stamp=$(date +%Y%m%d-%H%M%S)
          retention=${toString cfg.backupRetentionDays}
          mkdir -p "$state"

          while IFS=$'\t' read -r target source; do
            dst="$home/$target"
            want="$root/$source"
            [ -e "$want" ] || echo "dots: warning: $want does not exist, linking anyway" >&2
            if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$want" ]; then
              continue
            fi
            mkdir -p "$(dirname "$dst")"
            if [ -e "$dst" ] || [ -L "$dst" ]; then
              mv -T "$dst" "$dst.dots-backup-$stamp"
              printf '%s\n' "$dst.dots-backup-$stamp" >> "$state/backups"
              echo "dots: moved existing $dst to $dst.dots-backup-$stamp" >&2
            fi
            ln -sT "$want" "$dst"
          done < "$manifest"

          if [ -f "$state/manifest" ]; then
            while IFS=$'\t' read -r target _; do
              cut -f1 "$manifest" | grep -qxF -- "$target" && continue
              dst="$home/$target"
              if [ -L "$dst" ] && [[ "$(readlink "$dst")" == "$root"/* ]]; then
                rm "$dst"
                echo "dots: removed stale link $dst" >&2
              fi
            done < "$state/manifest"
          fi
          install -m644 "$manifest" "$state/manifest"

          # Prune backups this service made, once older than the retention.
          if [ "$retention" -gt 0 ] && [ -f "$state/backups" ]; then
            cutoff=$(( $(date +%s) - retention * 86400 ))
            : > "$state/backups.new"
            while IFS= read -r b; do
              [ -e "$b" ] || [ -L "$b" ] || continue
              s=''${b##*.dots-backup-}
              made=$(date -d "''${s:0:8} ''${s:9:2}:''${s:11:2}:''${s:13:2}" +%s 2>/dev/null) || made=$(date +%s)
              if [[ "$b" == "$home"/*.dots-backup-* ]] && [ "$made" -lt "$cutoff" ]; then
                rm -rf -- "$b"
                echo "dots: deleted old backup $b" >&2
              else
                printf '%s\n' "$b" >> "$state/backups.new"
              fi
            done < "$state/backups"
            mv "$state/backups.new" "$state/backups"
          fi
        '';
      };

      status = pkgs.writeShellApplication {
        name = "dots-status";
        runtimeInputs = [ pkgs.coreutils ];
        text = vars + ''
          bad=0
          while IFS=$'\t' read -r target source; do
            dst="$home/$target"
            want="$root/$source"
            if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$want" ]; then
              if [ -e "$want" ]; then s=ok; else s=dangling; bad=1; fi
            elif [ -L "$dst" ]; then s=wrong-target; bad=1
            elif [ -e "$dst" ]; then s=replaced; bad=1
            else s=missing; bad=1
            fi
            printf '%-13s ~/%s\n' "$s" "$target"
          done < "$manifest"
          if [ -s "$state/backups" ]; then
            echo
            echo "backups (deleted after ${toString cfg.backupRetentionDays} days):"
            while IFS= read -r b; do
              [ -e "$b" ] || [ -L "$b" ] && printf '  %s\n' "''${b#"$home"/}"
            done < "$state/backups"
          fi
          [ "$bad" = 0 ] || echo "fix: sudo systemctl restart dots  (replaced files get backed up, not lost)" >&2
          exit "$bad"
        '';
      };

      autoEntries = if builtins.pathExists repoConfigDir then builtins.readDir repoConfigDir else { };
    in
    {
      options.dots = {
        user = lib.mkOption {
          type = lib.types.str;
          default = meta.owner.username;
        };
        root = lib.mkOption {
          type = lib.types.str;
          default = "${meta.repoPath}/dotfiles";
          description = "Absolute path to the dotfiles directory on the host.";
        };
        links = lib.mkOption {
          type = with lib.types; attrsOf str;
          default = { };
          description = "Home-relative target -> dotfiles-relative source. Files or directories.";
        };
        backupRetentionDays = lib.mkOption {
          type = lib.types.ints.unsigned;
          default = 30;
          description = "Delete backups made by dots after this many days. 0 keeps them forever.";
        };
        autoLinkConfig = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Link every entry of dotfiles/config/ into ~/.config/.";
        };
      };

      config = {
        dots.links = lib.mkIf cfg.autoLinkConfig (
          lib.mapAttrs' (
            name: _: lib.nameValuePair ".config/${name}" (lib.mkDefault "config/${name}")
          ) autoEntries
        );

        warnings = lib.optional (self.outPath != meta.repoPath) ''
          dots: evaluating from ${self.outPath}, but links point into ${cfg.root}.
          Auto-linked entries were read from this checkout and may not exist there.
        '';

        assertions = [
          {
            assertion = lib.all (p: !(lib.hasPrefix "/" p) && !(lib.elem ".." (lib.splitString "/" p))) (
              lib.attrNames cfg.links ++ lib.attrValues cfg.links
            );
            message = "dots.links: paths must be relative and must not contain '..'";
          }
        ];

        systemd.services.dots = {
          description = "Link dotfiles from ${cfg.root}";
          wantedBy = [ "multi-user.target" ];
          unitConfig.RequiresMountsFor = [ user.home ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            User = cfg.user;
            Group = user.group;
            ExecStart = lib.getExe sync;
          };
        };

        environment.systemPackages = [ status ];
      };
    };
}
