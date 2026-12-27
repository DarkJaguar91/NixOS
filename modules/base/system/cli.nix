{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        python3
        git
        gh
        curl
        wget
      ];
    };
}
