# Command-line tools for every kind of host, headless included.
{
  flake.modules.nixos.cli =
    { lib, pkgs, ... }:
    {
      # mkBefore keeps this list ahead of Ryoku's packages, so these win when two
      # packages ship the same file (e.g. ffmpeg-headless vs Ryoku's full ffmpeg).
      environment.systemPackages = lib.mkBefore (with pkgs; [
        curl
        wget
        ncdu
        btop
        unzip
        ffmpeg-headless
      ]);
    };
}
