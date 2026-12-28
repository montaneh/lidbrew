#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
version=2.11.1
sha=d1ab0b72bb04127d1bc3c530a65521a69399149c772d18937e4b5a18a73ade98
mkdir -p build/deps
cd build/deps
if ! test -f sparkle.tar.xz || ! echo "$sha  sparkle.tar.xz" | shasum -a 256 -c - >/dev/null; then
  tmp=$(mktemp ./sparkle.XXXXXXXX)
  trap 'rm -f "$tmp"' EXIT
  curl -fLsS --http1.1 --connect-timeout 20 --speed-limit 512 --speed-time 45 --retry 3 "https://github.com/sparkle-project/Sparkle/releases/download/$version/Sparkle-$version.tar.xz" -o "$tmp"
  echo "$sha  $tmp" | shasum -a 256 -c - >/dev/null
  mv "$tmp" sparkle.tar.xz
fi
echo "$sha  sparkle.tar.xz" | shasum -a 256 -c -
tar -xf sparkle.tar.xz ./Sparkle.framework ./bin ./LICENSE
