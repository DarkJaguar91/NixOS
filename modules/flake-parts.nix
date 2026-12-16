# Enables `flake.modules.<class>.<name>`, the registry every feature file writes into.
{ inputs, ... }:
{
  imports = [ inputs.flake-parts.flakeModules.modules ];
  systems = [ "x86_64-linux" ];
}
