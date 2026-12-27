# 3D printing: slicer software. Add to a host with the `printing3d` module.
# OrcaSlicer's config (printer, filament and process profiles) lives in
# dotfiles/config/OrcaSlicer, linked to ~/.config/OrcaSlicer.
{
  flake.modules.nixos.printing3d =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        orca-slicer
      ];

      dots.links.".config/OrcaSlicer" = "config/OrcaSlicer";

      # Prusa's MCP server for Claude Code (sign in once with /mcp).
      claudeCode.mcpServers.prusa = {
        type = "http";
        url = "https://mcp.prusa3d.com/mcp";
      };

      # Machine profiles store the printer host's API key. A git clean filter
      # (wired up in .gitattributes) blanks printhost_apikey when git reads the
      # file, so the live config keeps its key but it never reaches the repo.
      programs.git = {
        enable = true;
        config.filter.orca-apikey = {
          clean = "${pkgs.gnused}/bin/sed -E 's#(\"printhost_apikey\": *)\"[^\"]*\"#\\1\"\"#'";
          smudge = "cat";
        };
      };
    };
}
