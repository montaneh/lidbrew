#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=build/LidBrew.app
resources="$app/Contents/Resources"
icons=build/LidBrew.iconset
mkdir -p "$app/Contents/MacOS" "$resources" "$icons"
for size in 16 32 128 256 512; do
  for scale in 1 2; do
    suffix=""
    if [ "$scale" = 2 ]; then suffix="@2x"; fi
    sips -Z "$((size*scale))" Assets/LidBrew.png --out "$icons/icon_${size}x${size}${suffix}.png" >/dev/null
  done
done
iconutil -c icns "$icons" -o "$resources/LidBrew.icns"
cp "$icons/icon_128x128@2x.png" "$resources/LidBrew.png"
{ echo 'let guardScript = #"""'; cat guard.sh; echo '"""#'; } > build/Guard.swift
swiftc -target "$(uname -m)-apple-macosx14.0" -O Panel.swift Confirmation.swift Protection.swift Clients.swift Temperature.swift Integration.swift Authorization.swift Settings.swift main.swift build/Guard.swift -o "$app/Contents/MacOS/LidBrew"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIconFile</key><string>LidBrew.icns</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string></array>
<key>CFBundleIdentifier</key><string>com.montaneh.LidKeeper</string>
<key>CFBundleExecutable</key><string>LidBrew</string>
<key>CFBundleName</key><string>LidBrew</string>
<key>CFBundleDisplayName</key><string>LidBrew</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>2.3.0</string>
<key>CFBundleVersion</key><string>13</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign "${LIDBREW_SIGN_IDENTITY:--}" "$app"
codesign --verify --strict "$app"
