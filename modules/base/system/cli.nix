{
  flake.modules.nixos.base =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        claude-code
        python3
        git
        gh
        curl
        wget
      ];
    };
}
