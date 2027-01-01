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
  hardware/   firmware.nix      -> firmware (fwupd, microcode, all firmware)
              storage.nix       -> storage  (fstrim, scrub, smartd, nvme-cli…)
              laptop.nix        -> laptop   (latest kernel, pipewire, bt, ppd, bolt)
  programs/   cli.nix           -> cli      (nvim, git, gh, bat, eza, claude-code…)
              fish.nix          -> fish     (fish + tide as vendor plugins)
  users/      brandon.nix       -> brandon  (user + thin home-manager)
  desktop/    desktop.nix       -> desktop  (Umbriel + Noctalia + greeter + Luciole)
              canopy.nix        -> desktop  (what the Canopy launcher/capture tool needs)
              claude-desktop.nix -> desktop (official .deb in an FHS environment)
  hosts/px13/ default.nix, disko.nix -> host-px13 + nixosConfigurations.px13
```

## Adding a host

1. `modules/hosts/<name>/default.nix`: define `flake.modules.nixos.host-<name>`
   importing the aspects it wants (skip `desktop`/`laptop` as needed) and
   `flake.nixosConfigurations.<name> = config.flake.lib.mkHost "<name>";`
2. `modules/hosts/<name>/disko.nix` for its disk layout.
3. Files are picked up automatically — just `git add` them (flakes only see tracked files).

## Daily use

```fish
nh os switch            # rebuild (flake path preset to ~/nixos-config)
nh os boot / test
nix flake update && nh os switch
nh clean all            # also runs automatically
fwupdmgr refresh && fwupdmgr update
charge-upto 100         # full charge before a trip (reverts to 80 on reboot)
```

## Notes

- Timezone: `services.automatic-timezoned` + geoclue (beaconDB). Never set `time.timeZone`.
- Disk: LUKS2 → BTRFS (`@root @home @nix @log @snapshots`), zstd:1, noatime, async discard. zram only.
- TPM2 unlock later: `sudo systemd-cryptenroll --tpm2-device=auto /dev/nvme0n1p2`
  then add `crypttabExtraOpts = [ "tpm2-device=auto" ];` on the luks device.
- The noctalia-greeter upstream repo is archived; we use the nixpkgs module.

[flake-parts]: https://flake.parts
[import-tree]: https://github.com/vic/import-tree
