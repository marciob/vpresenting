#!/bin/sh
# Builds vPresenting.app in this folder.
# Usage: ./build.sh [--install]
set -e
cd "$(dirname "$0")"
APP=vPresenting.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
swiftc -O main.swift -o "$APP/Contents/MacOS/vPresenting"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>vPresenting</string>
  <key>CFBundleIdentifier</key><string>local.vpresenting</string>
  <key>CFBundleName</key><string>vPresenting</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSCameraUsageDescription</key><string>vPresenting shows your camera in a floating bubble.</string>
</dict></plist>
PLIST
codesign --force --sign - "$APP"
echo "Built $APP"

# With --install: put a copy in /Applications, so Spotlight and Launchpad find it.
[ "$1" = "--install" ] || exit 0
pkill -x vPresenting 2>/dev/null || true
rm -rf /Applications/vPresenting.app
cp -R "$APP" /Applications/
echo "Installed /Applications/vPresenting.app"
