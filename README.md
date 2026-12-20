# Ryoku on NixOS: multi-host config

The repo lives at `~/.config/NixOS` (a git repo owned by brandon), and
`/etc/nixos` is a symlink to it. Nix flakes only see files that git tracks, so
`git add` new files before rebuilding.

This flake uses the [dendritic pattern](https://github.com/mightyiam/dendritic):
every `.nix` file under `modules/` is a [flake-parts](https://flake.parts)
module, loaded automatically by [import-tree](https://github.com/vic/import-tree).
Files contribute NixOS config to named **aspects** (`flake.modules.nixos.<name>`),
and each host picks the aspects it wants. Adding a file is enough; nothing has
to be listed in an imports list.

Paths containing `/_` are skipped by import-tree. That is how plain NixOS
files, such as a generated `_hardware-configuration.nix`, live in the tree.

## Layout

```
flake.nix                      inputs + mkFlake (import-tree ./modules)
modules/
  flake-parts.nix              systems, enables flake.modules
  packages/
    cli.nix                    curl, wget, btop, ...      -> cli
    dev.nix                    neovim, git, uv, ...       -> dev
    fun.nix                    terminal toys              -> fun
    gui.nix                    GUI apps, blueman, gvfs    -> gui
    gaming.nix                 Steam, ProtonPlus          -> gaming
    media.nix                  Discord                    -> media
  system/                      boot, nix, networking,     -> base
                               locale, services
  hardware/graphics.nix        shared graphics stack      -> base
  hardware/gpu-{amd,intel,nvidia}.nix                     -> gpu-<vendor>
  users/brandon.nix            the brandon account        -> brandon
  desktop/ryoku.nix            Ryoku desktop + settings   -> ryoku
  desktop/xembedsniproxy.nix   X11 tray icons -> SNI      -> gui
  desktop/_xembedsniproxy-package.nix   pinned build (see file)
  shell/helpers.nix            rebuild/update/clean fns   -> base
  hosts/px13/
    default.nix                nixosConfigurations.PX13 + px13 aspect
    audio.nix                  PX13 speaker fix           -> px13
    _hardware-configuration.nix
```

Several files can add to the same aspect (everything tagged `base` above
merges into one module). `base` stays safe for a headless machine; anything
graphical belongs in `gui`, `gaming`, `media` or `ryoku`. Anything only one machine needs goes in
that host's aspect.

## Rebuild

`nixos-rebuild` picks `nixosConfigurations.<hostname>` automatically:

```bash
sudo nixos-rebuild switch --flake /etc/nixos
```

or use the `rebuild` / `update` shell helpers. Ryoku's Hub updater finds the
host the same way.

## Adding a host (e.g. the desktop)

1. On the new machine, run `nixos-generate-config --show-hardware-config` and
   save the output as `modules/hosts/<name>/_hardware-configuration.nix`.
2. Create `modules/hosts/<name>/default.nix`:

   ```nix
   { config, inputs, ... }:

   {
     flake.nixosConfigurations.<Hostname> = inputs.nixpkgs.lib.nixosSystem {
       modules = with config.flake.modules.nixos; [
         base
         brandon
         ryoku      # drop ryoku and gui on a headless host
         cli
         dev
         fun
         gui
         gaming
         media
         gpu-nvidia # or gpu-amd / gpu-intel; hybrids can list several
         <name>
       ];
     };

     flake.modules.nixos.<name> = {
       imports = [ ./_hardware-configuration.nix ];
       networking.hostName = "<Hostname>";
       system.stateVersion = "26.11"; # the NixOS release it was installed with
     };
   }
   ```

   The attribute name must match `networking.hostName` for the automatic
   host selection to work.
3. Make sure `/etc/ryoku/user-password.hash` exists on that machine
   (`mkpasswd > /etc/ryoku/user-password.hash`, mode 0600) before the first
   switch, then run `sudo nixos-rebuild switch --flake /etc/nixos#<Hostname>`.

## Notes

- Boot is UEFI with systemd-boot for every host (`system/boot.nix`). A BIOS
  machine would need its own boot settings in its host aspect.
- The kernel defaults to `linuxPackages_latest`; a host can override
  `boot.kernelPackages` in its aspect.
- Ryoku's channel-switch editor (`ryoku-nix-update track`) expects the old
  single-file installer layout and may refuse to edit this one. Normal Hub
  updates (advancing the `ryoku` input and rebuilding) are unaffected.
