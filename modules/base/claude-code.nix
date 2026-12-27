# Claude Code user config, declared from Nix.
#
# MCP servers:
#   claudeCode.mcpServers.prusa = { type = "http"; url = "https://mcp.prusa3d.com/mcp"; };
# Plugins (marketplace name -> GitHub repo + plugins to enable from it):
#   claudeCode.plugins.effortless = { repo = "HeyCubit/effortless"; enable = [ "effortless" ]; };
#
# ~/.claude.json (MCP servers) and ~/.claude/settings.json (plugins) are
# Claude Code's mutable state, so they can't be symlinks. Instead a oneshot
# service (as the user, on boot and whenever the declared set changes on
# switch) merges the declared entries into them:
#   - declared entries are added, or overwritten if edited by hand
#   - entries declared before but no longer declared are removed
#   - entries added by hand (`claude mcp add`, `/plugin install`) are left alone
# OAuth logins live in ~/.claude/.credentials.json and survive rewrites.
# Claude Code clones/updates the marketplaces itself on its next start.
#
# Skills from Everything Claude Code (the `ecc` flake input) are linked
# one by one into ~/.claude/skills/<name> (read-only, from the store):
#   claudeCode.skills = [ "tdd-workflow" ];
# Skills you add there by hand are left alone. A skill removed from the list
# leaves a dangling link behind; delete it by hand.
{ config, inputs, ... }:
let
  inherit (config) meta;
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
      cfg = config.claudeCode;
      user = config.users.users.${cfg.user};
      home = lib.escapeShellArg user.home;
      json = name: value: pkgs.writeText "claude-${name}.json" (builtins.toJSON value);

      marketplaces = lib.mapAttrs (_: m: {
        source = {
          source = "github";
          inherit (m) repo;
        };
      }) cfg.plugins;
      enabledPlugins = lib.listToAttrs (
        lib.concatLists (
          lib.mapAttrsToList (market: m: map (p: lib.nameValuePair "${p}@${market}" true) m.enable) cfg.plugins
        )
      );

      sync = pkgs.writeShellApplication {
        name = "claude-config-sync";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.jq
        ];
        text = ''
          state=${home}/.local/state/claude-mcp
          mkdir -p "$state" ${home}/.claude

          # merge FILE KEY DECLARED_JSON: replace the entries of .KEY that we
          # managed last time with the declared ones, keep the rest.
          merge() {
            local file=$1 key=$2 declared=$3 managed="$state/managed-$2"
            [ -f "$managed" ] || echo '[]' > "$managed"
            [ -f "$file" ] || echo '{}' > "$file"
            tmp=$(mktemp "$file.XXXXXX")
            jq --arg key "$key" --slurpfile declared "$declared" --slurpfile prev "$managed" '
              .[$key] = (
                (.[$key] // {})
                | with_entries(select(.key as $k | $prev[0] | index($k) | not))
              ) + $declared[0]
            ' "$file" > "$tmp"
            chmod --reference="$file" "$tmp"
            mv "$tmp" "$file"
            jq 'keys' "$declared" > "$managed"
          }

          # Older versions kept the MCP list under this name.
          [ -f "$state/managed" ] && mv "$state/managed" "$state/managed-mcpServers"

          merge ${home}/.claude.json mcpServers ${json "mcp-servers" cfg.mcpServers}
          merge ${home}/.claude/settings.json extraKnownMarketplaces ${json "marketplaces" marketplaces}
          merge ${home}/.claude/settings.json enabledPlugins ${json "enabled-plugins" enabledPlugins}
        '';
      };
    in
    {
      options.claudeCode = {
        user = lib.mkOption {
          type = lib.types.str;
          default = meta.owner.username;
        };
        mcpServers = lib.mkOption {
          type = with lib.types; attrsOf (attrsOf anything);
          default = { };
          description = "User-scope MCP servers, in Claude Code's mcpServers JSON shape.";
        };
        plugins = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule {
              options = {
                repo = lib.mkOption {
                  type = lib.types.str;
                  description = "GitHub owner/repo of the marketplace.";
                };
                enable = lib.mkOption {
                  type = with lib.types; listOf str;
                  default = [ ];
                  description = "Plugins from this marketplace to enable.";
                };
              };
            }
          );
          default = { };
          description = "Plugin marketplaces, keyed by marketplace name (the part after @).";
        };
        skills = lib.mkOption {
          type = with lib.types; listOf str;
          default = [
            "coding-standards"
            "search-first"
            "tdd-workflow"
            "security-review"
          ];
          description = "Skill directories from ECC's skills/ to link into ~/.claude/skills.";
        };
      };

      config = {
        environment.systemPackages = [ pkgs.claude-code ];

        # NixOS/Home Manager/nix-darwin package and option search.
        claudeCode.mcpServers.nixos = {
          type = "stdio";
          command = lib.getExe pkgs.mcp-nixos;
          args = [ ];
        };

        claudeCode.plugins = {
          claude-code-mods = {
            repo = "karanb192/claude-code-mods";
            enable = [ "cache-tax" ];
          };
          claude-flightdeck = {
            repo = "scasella/claude-flightdeck";
            enable = [ "flightdeck" ];
          };
          effortless = {
            repo = "HeyCubit/effortless";
            enable = [
              "effortless"
              "textless"
            ];
          };
          claude-reflect-marketplace = {
            repo = "BayramAnnakov/claude-reflect";
            enable = [ "reflect-mod" ];
          };
        };

        systemd.tmpfiles.rules = [
          "d ${user.home}/.claude/skills 0755 ${cfg.user} ${user.group} -"
        ]
        ++ map (s: "L+ ${user.home}/.claude/skills/${s} - - - - ${inputs.ecc}/skills/${s}") cfg.skills;

        systemd.services.claude-mcp = {
          description = "Sync declared MCP servers and plugins into Claude Code's config";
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
      };
    };
}
