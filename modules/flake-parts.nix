# flake-parts plumbing shared by every module in this tree.
{ inputs, ... }:

{
  # Provides the `flake.modules.<class>.<aspect>` option the other files
  # contribute to. Several files may define the same aspect; they merge.
  imports = [ inputs.flake-parts.flakeModules.modules ];

  systems = [ "x86_64-linux" ];
}
