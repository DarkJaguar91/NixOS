# Aspect: desktop — Flatpak, with Flathub already added for every user.
# Apps are installed by hand (`flatpak install flathub <app>`), not from here.
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    {
      services.flatpak.enable = true;

      # Flatpak picks up remotes from this directory by itself.
      environment.etc."flatpak/remotes.d/flathub.flatpakrepo".source = pkgs.fetchurl {
        url = "https://dl.flathub.org/repo/flathub.flatpakrepo";
        hash = "sha256-M3HdJQ5h2eFjNjAHP+/aFTzUQm9y9K+gwzc64uj+oDo=";
      };
    };
}
