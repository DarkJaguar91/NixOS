# Terminal eye candy.
{
  flake.modules.nixos.fun =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        unimatrix
        cbonsai
        lavat
        fetch
      ];
    };
}
