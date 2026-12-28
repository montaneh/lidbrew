#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=build/LidBrew.app
codesign --verify --deep --strict "$app"
lipo "$app/Contents/MacOS/LidBrew" -verify_arch arm64 x86_64
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
name="LidBrew-$version-universal.dmg"
grep -Fq "$name" website/index.html
if [ ! -x build/dmg-tools/bin/dmgbuild ]; then
  python3 -m venv build/dmg-tools
  build/dmg-tools/bin/pip install dmgbuild==2.0.0 ds_store==1.3.4 mac_alias==2.2.4
fi
swift Packaging/background.swift
dest=$(mktemp -d "$PWD/build/install.XXXXXXXX")
trap 'rm -rf "$dest"' EXIT
build/dmg-tools/bin/dmgbuild -s Packaging/dmg.py LidBrew "$dest/$name"
hdiutil verify "$dest/$name"
mv "$dest/$name" website/
(cd website && shasum -a 256 "$name" > SHA256.txt)
