#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq
# Pin ./sources.json to the build Epic's stable download link points at now.
# The public link redirects to a versioned CDN URL; that URL is what we pin.
# Run it, then rebuild:
#   ./pkgs/epic-games-launcher/update.sh && sudo nixos-rebuild switch --flake .
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

public=https://launcher-public-service-prod06.ol.epicgames.com/launcher/api/installer/download/EpicGamesLauncher-x86_64.deb

url=$(curl -fsSIL -o /dev/null -w '%{url_effective}' "$public")
url=${url%%\?*}
# .../Builds/EGLv2/<version>/Linux/EpicGamesLauncher-x86_64.deb
version=$(sed -E 's|.*/EGLv2/([^/]+)/Linux/.*|\1|' <<<"$url" | sed 's/%2B/+/g')

if [ -z "$version" ] || [ "$version" = "$url" ]; then
  echo "epic-games-launcher: could not read a version from $url" >&2
  exit 1
fi

if [ -f sources.json ] && [ "$(jq -r .version sources.json)" = "$version" ]; then
  echo "epic-games-launcher: already at $version"
  exit 0
fi

hash=$(nix --extra-experimental-features nix-command store prefetch-file --json "$url" | jq -r .hash)

jq -n --arg version "$version" --arg url "$url" --arg hash "$hash" \
  '{version: $version, url: $url, hash: $hash}' >sources.json
echo "epic-games-launcher: pinned $version"
