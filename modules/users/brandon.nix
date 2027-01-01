# Aspect: brandon — the user account (NixOS side) + home-manager (home side).
# Home-manager is kept deliberately thin so it doesn't fight chezmoi over
# dotfiles; migrate pieces into `flake.modules.homeManager.brandon` over time.
{ inputs, config, ... }:
let
  hm = config.flake.modules.homeManager;
in
{
  flake.modules.nixos.brandon =
    { pkgs, ... }:
    {
      imports = [ inputs.home-manager.nixosModules.home-manager ];

      users.users.brandon = {
        isNormalUser = true;
        description = "Brandon Talbot";
        shell = pkgs.fish;
        extraGroups = [
          "wheel"
          "networkmanager"
          "video"
          "audio"
          "input"
          "render"
        ];
      };

      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        backupFileExtension = "hm-bak";
        extraSpecialArgs = { inherit inputs; };
        users.brandon.imports = [ hm.brandon ];
      };
    };

  flake.modules.homeManager.brandon = {
    home = {
      username = "brandon";
      homeDirectory = "/home/brandon";
      stateVersion = "27.05";
    };

    # Identity lives in ~/.config/git/config; a chezmoi ~/.gitconfig still layers on top.
    programs.git = {
      enable = true;
      settings = {
        user.name = "Brandon Talbot";
        user.email = "3388903+DarkJaguar91@users.noreply.github.com";
        init.defaultBranch = "main";
        pull.rebase = true;
        # What `gh auth setup-git` would write; it can't edit this read-only file.
        # The empty entry clears any previously configured helpers.
        credential = {
          "https://github.com".helper = [
            ""
            "!gh auth git-credential"
          ];
          "https://gist.github.com".helper = [
            ""
            "!gh auth git-credential"
          ];
        };
      };
    };

    programs.home-manager.enable = true;
  };
}
