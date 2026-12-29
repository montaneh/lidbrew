#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' build/LidBrew.app/Contents/Info.plist)
name="LidBrew-$version-universal.dmg"
grep -Fq "$name" website/index.html
grep -Fq "https://montaneh.github.io/lidbrew-site/$name" website/appcast.xml
(cd website && shasum -a 256 -c SHA256.txt)
build/deps/bin/sign_update --account lidbrew-montaneh --verify website/appcast.xml
dir=$(mktemp -d "$PWD/build/public.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
remote=https://github.com/montaneh/lidbrew-site.git
gitpublic() { git -c http.version=HTTP/1.1 -c http.postBuffer=33554432 -c credential.helper= -c 'credential.helper=!gh auth git-credential' "$@"; }
gitpublic clone --depth=1 "$remote" "$dir"
for f in index.html site.css site.js dawn.png mark.png before-after.webp overnight.webp "$name" SHA256.txt appcast.xml; do
  cp "website/$f" "$dir/"
done
cd "$dir"
touch .nojekyll
git add -- .nojekyll index.html site.css site.js dawn.png mark.png before-after.webp overnight.webp "$name" SHA256.txt appcast.xml
git -c user.name=montaneh -c user.email=montaneh@users.noreply.github.com commit -m "Publish LidBrew $version"
gitpublic push origin HEAD:main
