#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=build/LidKeeper.app
mkdir -p "$app/Contents/MacOS"
{ echo 'let guardScript = #"""'; cat guard.sh; echo '"""#'; } > build/Guard.swift
swiftc -target "$(uname -m)-apple-macosx14.0" -O Panel.swift Protection.swift main.swift build/Guard.swift -o "$app/Contents/MacOS/LidKeeper"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.montaneh.LidKeeper</string>
<key>CFBundleExecutable</key><string>LidKeeper</string>
<key>CFBundleName</key><string>LidKeeper</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.3.1</string>
<key>CFBundleVersion</key><string>5</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
codesign --verify --strict "$app"
