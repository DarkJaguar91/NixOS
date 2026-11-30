#!/usr/bin/env bash
# Formats every .nix file in the repo in place (the old `nix fmt`).
# nixfmt-tree is treefmt preconfigured with RFC-style nixfmt; it walks the
# tree from the repo root and leaves non-Nix files alone. Extra args go to
# treefmt (e.g. --ci to fail on unformatted files).
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
exec nix-shell -p nixfmt-tree --run "treefmt $*"
