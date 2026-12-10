# Hermes Agent (Nous Research) CLI, from the upstream flake.
# The curl installer can't be used here: it fetches generic uv/Python binaries.
{ inputs, ... }:
{
  flake.modules.nixos.server =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
    };
}
