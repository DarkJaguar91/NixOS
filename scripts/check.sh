#!/usr/bin/env bash
# Evaluates every host's toplevel without building it (the old `nix flake
# check`): printing the .drv path forces full module evaluation, which
# catches bad options, type errors and broken overlays.
# Usage: scripts/check.sh [host...]   (default: every host)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."

if [ "$#" -eq 0 ]; then
  mapfile -t hosts < <(nix-instantiate --eval --json -E \
    'builtins.attrNames (import ./.).nixosConfigurations' | tr -d '[]"' | tr ',' '\n')
else
  hosts=("$@")
fi

status=0
for host in "${hosts[@]}"; do
  if drv=$(nix-instantiate --eval --raw -E \
    "(import ./.).nixosConfigurations.\"$host\".config.system.build.toplevel.drvPath"); then
    echo "ok   $host  $drv"
  else
    echo "FAIL $host" >&2
    status=1
  fi
done
exit "$status"
