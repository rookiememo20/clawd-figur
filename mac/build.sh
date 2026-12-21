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
  <key>CFBundleShortVersionString</key><string>0.16.0</string>
  <key>CFBundleVersion</key><string>38</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
P
xcrun swiftc -swift-version 5 -O -target arm64-apple-macosx13.0 -o "$app/Contents/MacOS/Clawd-Figur" *.swift
# A certificate of your own named "Clawd Signatur" keeps the Accessibility
# permission across versions; without one each build gets a signature of its own.
id=$(security find-identity -p codesigning 2>/dev/null | awk '/"Clawd Signatur"/ { print $2; exit }')
codesign --force --sign "${id:--}" "$app"
echo "Fertig: $app"
