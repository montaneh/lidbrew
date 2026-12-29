#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:---release}
case "$mode" in
  --site-only|--release) ;;
  *) echo "Usage: $0 [--site-only|--release]" >&2; exit 2 ;;
esac
mkdir -p build
dir=$(mktemp -d "$PWD/build/public.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
node WebsiteSource/build.mjs --manifest > "$dir/manifest"
node WebsiteSource/check.mjs
version=$(node WebsiteSource/build.mjs --version)
name="LidBrew-$version-universal.dmg"
check_download() {
  grep -Fq "https://montaneh.github.io/lidbrew-site/$name" "$1/appcast.xml"
  grep -Fq "<sparkle:shortVersionString>$version</sparkle:shortVersionString>" "$1/appcast.xml"
  (cd "$1" && test "$(shasum -a 256 "$name")" = "$(cat SHA256.txt)")
}
if [ "$mode" = --release ]; then
  grep -Fq "<key>CFBundleShortVersionString</key><string>$version</string>" build.sh
  test "$version" = "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' build/LidBrew.app/Contents/Info.plist)"
  check_download website
  build/deps/bin/sign_update --account lidbrew-montaneh --verify website/appcast.xml
  printf '%s\n' "$name" SHA256.txt appcast.xml >> "$dir/manifest"
fi
remote=https://github.com/montaneh/lidbrew-site.git
gitpublic() { git -c http.version=HTTP/1.1 -c http.postBuffer=33554432 -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"; }
gitpublic clone --depth=1 --branch main "$remote" "$dir/pages"
if [ "$mode" = --site-only ]; then
  # Verify against the live release, even in a checkout with no local app or signing key.
  check_download "$dir/pages"
fi
while IFS= read -r f; do
  mkdir -p "$dir/pages/$(dirname "$f")"
  cp "website/$f" "$dir/pages/$f"
  git -C "$dir/pages" add -- "$f"
done < "$dir/manifest"
cd "$dir/pages"
touch .nojekyll
git add -- .nojekyll
if [ "$mode" = --site-only ]; then
  git diff --cached --exit-code -- '*.dmg' SHA256.txt appcast.xml
fi
if git diff --cached --quiet; then echo "Site is already up to date."; exit 0; fi
git diff --cached --stat
git -c user.name=montaneh -c user.email=montaneh@users.noreply.github.com commit -m "Publish LidBrew $version ($mode)"
gitpublic push origin HEAD:main
