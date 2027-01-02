# nixos-config

Dendritic NixOS config: [flake-parts] + [import-tree]. Every `.nix` file under
`modules/` is a flake-parts module that contributes to one or more **aspects**
(`flake.modules.nixos.<aspect>` / `flake.modules.homeManager.<aspect>`).
Hosts are just a list of aspects plus their own hardware bits.

```
modules/
  flake/      parts.nix (systems, formatter), lib.nix (mkHost helper)
  nix/        settings.nix      -> base     (flakes, caches, nh)
  system/     base.nix          -> base     (boot, auto-timezone, NM, zram)
              secure-boot.nix   -> secure-boot (lanzaboote; not enabled yet, see below)
  hardware/   firmware.nix      -> firmware (fwupd, microcode, all firmware)
              storage.nix       -> storage  (fstrim, scrub, smartd, nvme-cli…)
              pc.nix            -> pc       (latest kernel, graphics, pipewire, bt, ppd)
              laptop.nix        -> laptop   (bolt, backlight, battery tools; on top of pc)
              le-audio/         -> le-audio (Bluetooth LE Audio + BlueZ patches)
              convertible/      -> convertible (tablet mode: rotation, backlight, on-screen keyboard)
  programs/   cli.nix           -> cli      (git, gh, bat, eza, claude-code, nixfmt…)
              neovim.nix        -> cli      (nvim, its build tools, nix-ld for Mason)
              fish.nix          -> fish     (fish + tide as vendor plugins)
              gaming.nix        -> gaming   (Steam, GameMode, MangoHud, ProtonPlus)
              printing-3d.nix   -> printing-3d (OrcaSlicer)
  users/      brandon.nix       -> brandon  (user + thin home-manager)
  desktop/    desktop.nix       -> desktop  (Pollen: compositor, shell, login screen, Luciole)
              apps.nix          -> desktop  (Loupe, mpv, Papers, Krita, Rnote + default apps)
              canopy.nix        -> desktop  (what the Canopy launcher/capture tool needs)
              flatpak.nix       -> desktop  (Flatpak with Flathub)
              claude-desktop.nix -> desktop (official .deb in an FHS environment)
  hosts/px13/ default.nix, disko.nix -> host-px13 + nixosConfigurations.px13 (laptop)
  hosts/darkjaguar/ default.nix, disko.nix -> host-darkjaguar + nixosConfigurations.darkjaguar (desktop)
```

## Installing from scratch

The steps use `px13`; for the desktop, use `darkjaguar` everywhere instead. Its
`disko.nix` erases only the 1 TB system NVMe; the 2 TB `storage` btrfs is kept and
mounted at `/mnt/storage`. For TPM enrolment its LUKS partition is
`/dev/disk/by-id/nvme-NVMe_CA6-8D1024_0023065003F2-part2` (nvme0/nvme1 can swap).

**This erases the disk named in `disko.nix`.** Push this repo first, then boot the
NixOS installer USB in UEFI mode, with Secure Boot off.

1. Connect to the internet (`nmtui`) and get the config:

   ```bash
   git clone -b main https://github.com/DarkJaguar91/NixOS.git ~/nixos-config
   cd ~/nixos-config
   export NIX_CONFIG="experimental-features = nix-command flakes"
   ```

2. Check that `device` in `modules/hosts/px13/disko.nix` is the disk you want to erase:

   ```bash
   ls -l /dev/disk/by-id/ | grep nvme
   ```

3. Put the disk passphrase where disko reads it. The installer runs from memory, so
   this file is gone after a reboot. Type carefully, as it asks only once:

   ```bash
   read -rsp 'Disk passphrase: ' p; printf %s "$p" > /tmp/secret.key; unset p
   ```

4. Erase, partition and mount the disk, then install:

   ```bash
   sudo -E nix run --inputs-from . disko -- --mode destroy,format,mount --flake .#px13
   sudo nixos-install --flake .#px13 --no-root-passwd
   ```

5. **Set your login password.** It is not stored in this repo, so skipping this
   locks you out. Root has no password; use `sudo`.

   ```bash
   sudo nixos-enter --root /mnt -c 'passwd brandon'
   ```

6. Copy the config to its permanent place, then reboot:

   ```bash
   sudo mkdir -p /mnt/home/brandon
   sudo cp -r ~/nixos-config /mnt/home/brandon/
   sudo nixos-enter --root /mnt -c 'chown -R brandon:users /home/brandon'
   reboot
   ```

7. After logging in: `gh auth login`, then `chezmoi init --apply https://github.com/DarkJaguar91/dotfiles.git`.
   Turn on the charge limit in Pollen's power tab.

If you forgot step 5, boot the USB again, repeat steps 1 and 3, run the disko command
with `--mode mount` (**not** `destroy`), and do step 5.

## Secure Boot and TPM unlock

Optional. Do it in this order, and keep the disk passphrase: it is the fallback
whenever the TPM refuses.

1. Create the signing keys. They stay in `/var/lib/sbctl`, readable only by root:

   ```bash
   sudo nix run nixpkgs#sbctl -- create-keys
   ```

2. Uncomment `secure-boot` in `modules/hosts/px13/default.nix`, run `nh os boot`,
   reboot, and check with `sudo sbctl verify`. Unsigned files under `EFI/nixos/`
   are normal. Everything else should be signed.
3. Run `systemctl reboot --firmware-setup`. In the Secure Boot settings, choose setup
   mode, or delete only the **Platform Key (PK)**. Don't clear *all* keys, because that
   also removes the list of revoked boot files.
4. Back in NixOS, enrol the keys and reboot. `--microsoft` keeps firmware components
   signed by Microsoft working:

   ```bash
   sudo sbctl enroll-keys --ignore-immutable --microsoft
   ```

5. `bootctl status` should now say `Secure Boot: enabled (user)`. If not, turn it on
   in the firmware settings. Set a firmware password too, or anyone can turn it off.
6. Only now add TPM unlock, with a PIN:

   ```bash
   sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 --tpm2-with-pin=yes /dev/nvme0n1p2
   ```

   Then add `crypttabExtraOpts = [ "tpm2-device=auto" ];` to `settings` of the luks
   partition in `disko.nix` and rebuild.

Don't leave out `--tpm2-pcrs` and `--tpm2-with-pin`. Without them the TPM hands the disk
key to anything booted on this laptop, including a thief's USB stick. If a firmware
update makes the TPM refuse, unlock with the passphrase and repeat step 6 with
`--wipe-slot=tpm2` added.

## Adding a host

1. `modules/hosts/<name>/default.nix`: define `flake.modules.nixos.host-<name>`
   importing the aspects it wants (`pc` for real hardware, plus `laptop` on laptops; skip `desktop` for headless) and
   `flake.nixosConfigurations.<name> = config.flake.lib.mkHost "<name>";`
2. `modules/hosts/<name>/disko.nix` for its disk layout.
3. Files are picked up automatically — just `git add` them (flakes only see tracked files).

## Daily use

```fish
nh os switch            # rebuild (flake path preset to ~/nixos-config)
nh os boot / test
unbox nh os switch      # same, from Claude Desktop's terminal (its sandbox blocks sudo)
nix flake update && nh os switch
nh clean all            # also runs automatically
fwupdmgr refresh && fwupdmgr update
nix fmt                 # format; also `statix check` and `deadnix`
```

## Notes

- Timezone: `services.automatic-timezoned` + geoclue (beaconDB). Never set `time.timeZone`.
- Disk: LUKS2 → BTRFS (`@root @home @nix @log @snapshots`), zstd:1, noatime, async discard. zram only.
- Games: set the launch options in Steam to `gamemoderun mangohud %command%` to use
  GameMode and MangoHud.
- Battery: the 80% charge limit is a switch in Pollen's power tab. Turn it off
  for a full charge before a trip.
- Pollen is built from my fork, and no binary cache has it, so updating it compiles it.

[flake-parts]: https://flake.parts
[import-tree]: https://github.com/vic/import-tree
