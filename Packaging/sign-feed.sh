#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' build/LidBrew.app/Contents/Info.plist)
name="LidBrew-$version-universal.dmg"
account=lidbrew-montaneh
key=$(build/deps/bin/generate_keys --account "$account" -p)
test "$key" = "$(/usr/libexec/PlistBuddy -c 'Print :SUPublicEDKey' build/LidBrew.app/Contents/Info.plist)"
(cd website && shasum -a 256 -c SHA256.txt)
dir=$(mktemp -d "$PWD/build/feed.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
cp "website/$name" "$dir/"
notes="Packaging/notes/$version.html"
if [ -f "$notes" ]; then
  cp "$notes" "$dir/${name%.dmg}.html"
fi
build/deps/bin/generate_appcast --account "$account" --download-url-prefix "https://montaneh.github.io/lidbrew-site/" "$dir"
build/deps/bin/sign_update --account "$account" --verify "$dir/appcast.xml"
cp "$dir/appcast.xml" website/
