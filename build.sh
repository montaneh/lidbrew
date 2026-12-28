#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=build/Taskpresso.app
resources="$app/Contents/Resources"
icons=build/Taskpresso.iconset
mkdir -p "$app/Contents/MacOS" "$resources" "$icons"
for size in 16 32 128 256 512; do
  for scale in 1 2; do
    suffix=""
    if [ "$scale" = 2 ]; then suffix="@2x"; fi
    sips -Z "$((size*scale))" Assets/Taskpresso.png --out "$icons/icon_${size}x${size}${suffix}.png" >/dev/null
  done
done
iconutil -c icns "$icons" -o "$resources/Taskpresso.icns"
cp "$icons/icon_128x128@2x.png" "$resources/Taskpresso.png"
{ echo 'let guardScript = #"""'; cat guard.sh; echo '"""#'; } > build/Guard.swift
swiftc -target "$(uname -m)-apple-macosx14.0" -O Panel.swift Confirmation.swift Protection.swift Temperature.swift Integration.swift Authorization.swift Settings.swift main.swift build/Guard.swift -o "$app/Contents/MacOS/Taskpresso"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIconFile</key><string>Taskpresso.icns</string>
<key>CFBundleIdentifier</key><string>com.montaneh.LidKeeper</string>
<key>CFBundleExecutable</key><string>Taskpresso</string>
<key>CFBundleName</key><string>Taskpresso</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>2.0.0</string>
<key>CFBundleVersion</key><string>9</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
codesign --verify --strict "$app"
