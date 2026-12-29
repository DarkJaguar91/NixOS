# dhr-launcher: the trie launcher, standalone

Ported from `dhrruvsharma/shell` (GPL-3.0, see LICENSE). Only the **trie** style is
included: app names grow out of a seed at the left edge, one letter to a branch.
The wheel and card-catalogue styles are left out (they depend on that shell's lock-screen themes).

## In this repo
Copied from https://github.com/ooNyxoo/umbriel-dots (commit ae00b39). Installed and
started by `modules/desktop/shells/dhr-launcher.nix`, with noctalia as the shell only.
Changed here: colours are read from `~/.cache/dhr-launcher/colors.json`, so what
noctalia generates stays out of the repo.

`journalctl --user -u dhr-launcher` shows QML errors.

## Tweaks
- `services/BarLayout.qml`: pixels to keep free at each edge (set the one your Noctalia bar uses).
- `modules/control/ControlStyle.qml`: fonts, and the three wording strings.
- `services/DesktopTheme.qml`: which palette colors are the two accents.
- Usage counts live in `~/.cache/quickshell/appusage.json` (most-used branches grow thickest).
