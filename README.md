# NixOS Configuration

Dendritic-style config for four hosts: flake-parts modules, no flakes, no
home-manager. Inputs are pinned with [tack](https://github.com/manic-systems/tack).

| Host | Machine | Role |
|---|---|---|
| `DarkJaguar` | Ryzen 9 9900X + RX 9070 (RDNA4) | Gaming desktop |
| `AsusZ13` | ROG Flow Z13 2025 (Strix Halo) | Laptop/tablet |
| `AsusPX13` | ProArt PX13 GoPro Edition (Strix Halo) | 360 convertible |
| `DJServer` | Intel + RTX 2000 Ada | Headless server |

## Layout

```
default.nix                entry point: tack pins -> flake-parts + import-tree
.tack/                     pins.toml (what to pin) + pins.lock.json (what is pinned)
scripts/                   check.sh (eval every host), fmt.sh (format the tree)
pkgs/                      local packages, each exposed as pkgs.<name>
dotfiles/                  live-editable configs, symlinked into ~ (see below)
modules/
  core/                    glue: meta (owner facts), hosts -> nixosConfigurations,
                           packages (pkgs/ overlay)
  hosts/                   one file per machine: hardware facts + aggregate imports
  nixos/
    base/                  every host: nix/nh, boot, network, user, fish+tide,
                           git, neovim (LazyVim), claude-code,
                           maintenance (fwupd, smartd, fstrim), dots helper
    desktop/               umbriel (flake), noctalia + noctalia-greeter
                           (flakes), pipewire, bluetooth, USB automount, fonts,
                           kitty, firefox/discord/spotify, network timezone
    gaming/                latest kernel, Steam stack, Jovian SteamOS session
                           (a greeter session, no autostart) + Decky Loader, xpadneo
    hardware/              amd, amdgpu-gamemode-perf, nvidia, backlight, ASUS
                           Strix Halo (APU quirks), hhd (Z13 TDP/fans), convertible
                           (auto-rotate, on-screen keyboard), Z13 quirks
                           (copilot key, touchscreen outputs), XR glasses
    server/                DJServer: holyarrs, prowlarr + sabnzbd, seerr,
                           jellyfin, immich, caddy, homepage, auto-upgrade
    plex/                  Plex (legacy, imported by no host right now)
    printing/              3D printing: FreeCAD, OpenSCAD, OrcaSlicer
    laptop/                power: hhd (Z13) or power-profiles-daemon (PX13)
                           owns profiles, auto-cpufreq only as a fallback;
                           80% charge limit when hhd doesn't own it; upower
                           critical action
    netbird/               mesh VPN client (laptop + server)
```

Every file under `modules/` is a flake-parts module. Feature files contribute
to named aggregates (`flake.modules.nixos.base`, `.desktop`, `.gaming`, ...);
host files compose aggregates and become `nixosConfigurations` automatically.
Adding a feature = adding one file. Nothing central to edit.

`default.nix` feeds the tack pins to flake-parts as `inputs`, so modules use
`inputs.<name>` exactly as they would in a flake; no `flake.nix` is involved.

## Pins

`.tack/pins.toml` groups pins like `modules/nixos/`: `base`, `desktop`,
`gaming`, `server` (nixpkgs is ungrouped). A pin named like a `pkgs/` folder
(`holyarrs`, `moonfin`: fixed release downloads that follow tags) fills that
package's `src` and `version`. `pkgs/epic-games-launcher` keeps its own
`update.sh`, since Epic's version comes from a redirect, not a tag.
`pkgs/xr-linux-driver` is bumped by hand: its cargo vendor hash changes with
every tag.

## Dotfiles

`dotfiles/` is symlinked into `$HOME` by the `dots` helper
(`modules/nixos/base/dots.nix`, systemd-tmpfiles under the hood). Links point
at this repo checkout — **not** the nix store — so edits apply live without a
rebuild, while staying version-controlled.

Deliberately unmanaged runtime state:

- `~/.local/state/noctalia` — caches and notification history (only
  `settings.toml` is linked into the repo)
- `~/.config/fish/fish_variables` — tide's style (bootstrap in config.fish)
- noctalia/matugen theme outputs (kitty theme, `nvim/lua/matugen.lua`) —
  regenerated on wallpaper change, gitignored

## Usage

```sh
nh os switch                    # rebuild this host (NH_FILE/NH_ATTRP point at it)
nh os switch -f ~/.config/NixOS nixosConfigurations.DarkJaguar  # explicit host
sudo nixos-rebuild switch -f ~/.config/NixOS -A nixosConfigurations.DarkJaguar

tack update                     # move every pin, rewrite .tack/pins.lock.json
tack update desktop             # move one group (or one pin: tack update holyarrs)
tack look                       # show upstream drift without writing the lock
tack undo                       # revert the last tack edit

scripts/check.sh [host...]      # evaluate every (or the named) host without building
scripts/fmt.sh                  # format the tree (nixfmt-tree / treefmt)
```

`tack` is in nixpkgs (`nix run nixpkgs#tack -- update`). Commit the lock
after an update.

DJServer additionally runs `repo-upgrade.timer` daily at 04:30 (no
auto-reboot): it fast-forwards `~/.config/NixOS` on whatever branch is checked
out there, as brandon, and switches to it. A dirty or diverged checkout skips
the run. Push from any machine and it picks up the change overnight. Desktops
are rebuilt by hand.

## Fresh install / reinstall

Disks are partitioned by hand; each host file carries its own `fileSystems`
by UUID. Boot a NixOS ISO, partition/format/mount to `/mnt`, then:

```sh
# print the new disk UUIDs + kernel modules; copy them into
# modules/hosts/<host>.nix and push before installing
nixos-generate-config --root /mnt --show-hardware-config

nix-shell -p git --run 'git clone -b <branch> https://github.com/DarkJaguar91/NixOS /mnt/home/brandon/.config/NixOS'
sudo nixos-install -f /mnt/home/brandon/.config/NixOS -A nixosConfigurations.<host>
```

Then: set a password for brandon (`nixos-enter --root /mnt -c 'passwd
brandon'` before rebooting), `chown -R` the clone to brandon after first
boot, re-enroll netbird.

First boot on a fresh setup: tide auto-configures on the first shell, LazyVim
installs plugins on the first `nvim` launch.

## Migration status (2026-07)

The previous config lives at `~/NixOS` and stays untouched. Everything in
daily use has been ported, including the full DJServer stack and netbird.
Intentionally not ported (grab from the old repo if wanted later):

- vkBasalt + ReShade shader setup, mangowc compositor
- media extras (jellyfin-desktop, yacreader)
- kmscon console
- `claude-local` fish function (pointed at DJServer's ollama, since removed)
