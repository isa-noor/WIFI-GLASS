#!/bin/bash
# Builds "WiFi Glass.app" and a drag-to-Applications DMG in ./build
set -euo pipefail
cd "$(dirname "$0")"
APP="WiFi Glass"
OUT=build
APPDIR="$OUT/$APP.app"

echo "▸ Compiling"
swift build -c release
BIN="$(swift build -c release --show-bin-path)/WiFiGlass"

echo "▸ Assembling app bundle"
rm -rf "$OUT"
mkdir -p "$APPDIR/Contents/MacOS" "$APPDIR/Contents/Resources"
cp "$BIN" "$APPDIR/Contents/MacOS/WiFiGlass"
cp Resources/Info.plist "$APPDIR/Contents/Info.plist"

echo "▸ Drawing icon"
swiftc -O scripts/make_icon.swift -o "$OUT/make_icon" 2>/dev/null
"$OUT/make_icon" "$OUT/AppIcon.iconset"
iconutil -c icns "$OUT/AppIcon.iconset" -o "$APPDIR/Contents/Resources/AppIcon.icns"

echo "▸ Signing (ad-hoc, unsigned for distribution)"
codesign --force --deep --sign - "$APPDIR"

echo "▸ Making DMG"
mkdir -p "$OUT/dmg"
cp -R "$APPDIR" "$OUT/dmg/"
ln -s /Applications "$OUT/dmg/Applications"
hdiutil create -quiet -volname "$APP" -srcfolder "$OUT/dmg" -ov -format UDZO "$OUT/WiFi-Glass.dmg"
rm -rf "$OUT/dmg" "$OUT/make_icon" "$OUT/AppIcon.iconset"

echo "✓ Done: $APPDIR and $OUT/WiFi-Glass.dmg"
