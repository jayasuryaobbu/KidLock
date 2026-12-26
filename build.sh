#!/bin/sh
# Tests the key filter, then builds Kid Lock and installs it in ~/Applications.
set -e
cd "$(dirname "$0")"
mkdir -p build

swiftc KeyFilter.swift tests/main.swift -o build/tests
./build/tests

APP="build/KidLock.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
swiftc -O KeyFilter.swift StatusIcon.swift KeyboardBacklight.swift BlueSliderCell.swift main.swift -o "$APP/Contents/MacOS/KidLock"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>KidLock</string>
  <key>CFBundleIdentifier</key><string>local.kidlock</string>
  <key>CFBundleName</key><string>Kid Lock</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP"

mkdir -p "$HOME/Applications"
rm -rf "$HOME/Applications/KidLock.app"
cp -R "$APP" "$HOME/Applications/"
echo "Installed: $HOME/Applications/KidLock.app"
