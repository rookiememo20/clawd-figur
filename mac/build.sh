#!/bin/sh
# Builds Clawd-Figur.app beside this file.
set -e
cd "$(dirname "$0")"
app="Clawd-Figur.app"
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>local.clawdfigur</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleName</key><string>Clawd-Figur</string>
  <key>CFBundleExecutable</key><string>Clawd-Figur</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.6.0</string>
  <key>CFBundleVersion</key><string>7</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
P
xcrun swiftc -swift-version 5 -O -target arm64-apple-macosx13.0 -o "$app/Contents/MacOS/Clawd-Figur" *.swift
codesign --force --sign - "$app"
echo "Fertig: $app"
