#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq
# Pin ./sources.json to the newest stable (non-prerelease) GitHub release of
# kirodotdev/KiroCrew. Run it, then rebuild:
#   ./pkgs/kirocrew/update.sh && sudo nixos-rebuild switch --flake .
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

release=$(curl -fsSL https://api.github.com/repos/kirodotdev/KiroCrew/releases/latest)
tag=$(jq -r .tag_name <<<"$release")
version=${tag#v}
url=$(jq -r --arg name "KiroCrew-$version-x86_64.AppImage" \
  '.assets[] | select(.name == $name) | .browser_download_url' <<<"$release")

if [ -z "$url" ]; then
  echo "kirocrew: release $tag has no x86_64 AppImage" >&2
  exit 1
fi

if [ -f sources.json ] && [ "$(jq -r .version sources.json)" = "$version" ]; then
  echo "kirocrew: already at $version"
  exit 0
fi

# Downloads once into the store, so the rebuild after this reuses it.
hash=$(nix --extra-experimental-features nix-command store prefetch-file --json "$url" | jq -r .hash)

jq -n --arg version "$version" --arg url "$url" --arg hash "$hash" \
  '{version: $version, url: $url, hash: $hash}' >sources.json
echo "kirocrew: pinned $version"
