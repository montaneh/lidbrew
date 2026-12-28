#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=build/LidBrew.app
codesign --verify --strict "$app"
test "$(lipo -archs "$app/Contents/MacOS/LidBrew")" = arm64
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")" = 2.3.0
ditto -c -k --norsrc --keepParent "$app" website/LidBrew-2.3.0-arm64.zip
(cd website && shasum -a 256 LidBrew-2.3.0-arm64.zip > SHA256.txt)
