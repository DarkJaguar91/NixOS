# Ryoku on NixOS: multi-host config

The repo lives at `~/.config/NixOS` (a git repo owned by the owner, see `meta.nix`), and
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
  meta.nix                     owner (username, name, home) and repoPath
  packages/
    cli.nix                    curl, wget, btop, ...      -> cli
    dev.nix                    neovim, git, uv, ...       -> dev
    fun.nix                    terminal toys              -> fun
    gui.nix                    GUI apps, blueman, gvfs    -> gui
    gaming.nix                 Steam, ProtonPlus, GameMode -> gaming
    media.nix                  Discord                    -> media
  system/                      boot, nix, networking,     -> base
                               locale, services
  hardware/graphics.nix        shared graphics stack      -> base
  hardware/gpu-{amd,intel,nvidia}.nix                     -> gpu-<vendor>
  users/owner.nix              owner account, /etc/nixos  -> owner
  system/dots.nix              dots.files / dots.directories symlinks -> base
  system/maintenance.nix       smartd, btrfs scrub, fwupd, journal cap -> base (+gui alerts)
  system/disko.nix             enables disko (layouts are per host) -> disko
  desktop/ryoku-dots.nix       user.toml link, ryoku-backup/-restore -> ryoku
  desktop/ryoku.nix            Ryoku desktop + settings   -> ryoku
  desktop/luciole.nix          Luciole file manager       -> ryoku
  desktop/xembedsniproxy.nix   X11 tray icons -> SNI      -> gui
  desktop/_xembedsniproxy-package.nix   pinned build (see file)
  shell/helpers.nix            rebuild(-boot)/update/clean -> base
  hosts/px13/
    default.nix                nixosConfigurations.PX13 + px13 aspect
    audio.nix                  PX13 speaker fix           -> px13
    disko.nix                  PX13 disk layout (LUKS + btrfs) -> px13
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

Ryoku's Hub updater finds the host the same way. The `rebuild` /
`rebuild-boot` / `update` shell helpers name it explicitly instead
(`/etc/nixos#<hostName>`), so they still build the right host if the running
hostname differs.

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
         owner
         ryoku      # drop ryoku and gui on a headless host
         cli
         dev
         fun
         gui
         gaming
         media
         gpu-nvidia # or gpu-amd / gpu-intel; hybrids can list several
         disko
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

## Dotfiles

`dotfiles/` holds files linked into the owner's home by `dots` (see
`modules/system/dots.nix`). Home and repo location come from `meta.nix`
(`owner.home`, `repoPath`), so a different home only changes there.

- Link only files that are edited in place (e.g. `umbriel/user.toml`).
- Ryoku Hub settings (`~/.config/ryoku`) are saved by rename, which would break
  a link, so they are copied instead: `ryoku-backup` copies them into
  `dotfiles/ryoku/` (commit the result), `ryoku-restore` copies them back on a
  new host before the first desktop login. The backup refuses anything that
  looks like a credential, since this repo is public.

## Installing from scratch

Each host describes its own disk in `modules/hosts/<name>/disko.nix`
(`disko.devices`, added to the host's aspect) and includes the `disko` aspect.
PX13's is a 1G ESP plus LUKS2 holding btrfs with `@root`, `@home`, `@nix` and
`@log` subvolumes; copy it as a starting point and change the device and
layout to suit the machine. Everything on the host's disks is erased.

From the NixOS installer ISO, online (`nmtui`), as root:

```bash
nix-shell -p git
git clone -b ryoku https://github.com/DarkJaguar91/NixOS /tmp/NixOS
cd /tmp/NixOS
```

1. Pick the host. For a new machine, add it as above, include `disko`, and
   write its `disko.nix`. For DarkJaguar, delete `disko.enableConfig = false;`
   from `modules/hosts/dark-jaguar/disko.nix`.
2. Partition, encrypt (asks for the LUKS passphrase), format and mount at
   `/mnt`, using the disko version pinned in `flake.lock`:

   ```bash
   nix --extra-experimental-features "nix-command flakes" \
     run --inputs-from . disko -- --mode destroy,format,mount --flake .#<Hostname>
   ```

3. Generate the hardware config without filesystems (disko supplies those):

   ```bash
   nixos-generate-config --no-filesystems --show-hardware-config \
     > modules/hosts/<name>/_hardware-configuration.nix
   git add -A
   ```

4. Put the repo at `meta.repoPath`, owned by the owner (the first normal user
   gets uid 1000; `users` is gid 100), and install:

   ```bash
   mkdir -p /mnt/home/brandon/.config
   cp -a /tmp/NixOS /mnt/home/brandon/.config/NixOS
   chown -R 1000:100 /mnt/home/brandon
   nixos-install --flake /mnt/home/brandon/.config/NixOS#<Hostname> --no-root-passwd
   ```

5. Reboot, unlock the disk, and log in on a TTY (Ctrl+Alt+F2) as the owner
   with the initial password `changeme`. Then:
   - `passwd` (the initial password is in this public repo),
   - `ryoku-restore` to bring back the Hub settings before the first desktop
     login,
   - commit the new `_hardware-configuration.nix` (and the PX13 change).

`/etc/nixos` is linked to the repo on first boot.
