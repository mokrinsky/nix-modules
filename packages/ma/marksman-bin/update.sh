#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq gnused git
# Updates a package that fetches prebuilt binaries from GitHub releases:
# sets `version` to the latest release and every entry of `hashes` from the
# sha256 digests GitHub reports for the release assets (marksman publishes no
# checksums file). Everything is read from the package.nix next to this script
# (pname, GitHub repo from homepage, assets from hashes, asset names are
# "<repo name>-<asset>").
# Run from the repo root; with the `git` argument the change is committed.

set -eu -o pipefail

# `nix run .#update` runs the copy from the flake source in the store,
# map it back to the same directory in the checkout
dir=$(cd -- "$(dirname -- "$0")" >/dev/null 2>&1 && pwd -P)
case "$dir" in
  /nix/store/*) dir="$(git rev-parse --show-toplevel)/$(echo "$dir" | cut -d/ -f5-)" ;;
esac
pkg="$dir/package.nix"
cd "$dir"

pname=$(sed -nE 's/^\s*pname = "(.*)";/\1/p' "$pkg")
repo=$(sed -nE 's|^\s*homepage = "https://github.com/([^"]+)";|\1|p' "$pkg")
assets=$(sed -n '/hashes = {/,/};/p' "$pkg" | sed -nE 's/^\s*([A-Za-z0-9_.-]+) = "sha256-.*/\1/p')
old_version=$(sed -nE 's/^\s*version = "(.*)";/\1/p' "$pkg")

release=$(curl --silent --fail ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} \
  "https://api.github.com/repos/$repo/releases/latest")
tag=$(echo "$release" | jq -r .tag_name)
version=${tag#v}

sed -i -E "s/^(\s*)version = \".*\";/\1version = \"$version\";/" "$pkg"
for asset in $assets; do
  name="${repo#*/}-$asset"
  hex=$(echo "$release" | jq -r --arg n "$name" '.assets[] | select(.name == $n) | .digest // empty' | sed 's/^sha256://')
  if [ -z "$hex" ]; then
    echo "$pname: no digest for asset '$name' in $tag" >&2
    exit 1
  fi
  sri=$(nix hash to-sri --type sha256 "$hex")
  sed -i -E "s|^(\s*)$asset = \"sha256-.*\";|\1$asset = \"$sri\";|" "$pkg"
done

if [ "${1:-}" = "git" ] && ! git diff --quiet -- "$pkg"; then
  git add "$pkg"
  git commit -m "$pname: $old_version -> $version"
fi
