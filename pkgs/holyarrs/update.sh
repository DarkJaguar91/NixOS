#!/usr/bin/env nix-shell
#!nix-shell -i bash -p gh jq
# Pin ./sources.json to the newest HolyArrs release, then rebuild:
#   ./pkgs/holyarrs/update.sh && sudo nixos-rebuild switch --flake .
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

version=$(gh release view -R HolyArrs/HolyArrs --json tagName -q .tagName)
if [ "$(jq -r .version sources.json)" = "$version" ]; then
  echo "holyarrs: already at $version"
  exit 0
fi

url=https://github.com/HolyArrs/HolyArrs/releases/download/$version/holyarrs_${version}_linux_amd64
# Upstream SHA256SUMS is the source of truth for the hash.
hex=$(curl -fsSL "https://github.com/HolyArrs/HolyArrs/releases/download/$version/SHA256SUMS" |
  awk -v f="holyarrs_${version}_linux_amd64" '$2 == f { print $1 }')
[ -n "$hex" ] || { echo "holyarrs: no checksum for $version" >&2; exit 1; }
hash=$(nix --extra-experimental-features nix-command hash convert --hash-algo sha256 --to sri "$hex")

jq -n --arg version "$version" --arg url "$url" --arg hash "$hash" \
  '{version: $version, url: $url, hash: $hash}' >sources.json
echo "holyarrs: pinned $version"
