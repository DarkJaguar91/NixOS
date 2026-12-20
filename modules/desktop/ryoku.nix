# Ryoku desktop.
{ inputs, ... }:

{
  flake.modules.nixos.ryoku = {
    imports = [ inputs.ryoku.nixosModules.default ];

    programs.ryoku = {
      enable = true;
      hyperionPackages.enable = true; # ryoku-v2-switcher
      defaultCompositor = "umbriel";
      browser = "firefox";
      shell = "fish";
      optionalApps = [
        "prompt"
        "fastfetch"
        "yazi"
        "cli-tools"
        "git-tools"
        "pavucontrol"
        "songrec"
        "openrgb"
        "upscale"
        "gamescope"
        "gamemode"
        "mangohud"
      ];
      updateFlake = "/etc/nixos";
    };
  };
}
