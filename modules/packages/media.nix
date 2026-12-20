# Chat and media apps. Graphical, so leave this out on headless hosts.
{
  flake.modules.nixos.media =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        discord
      ];
    };
}
