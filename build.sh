#!/bin/bash
# Build Symbol Menu Bar (.app) with swiftc. No Xcode required.
set -euo pipefail

cd "$(dirname "$0")"

APP="SymbolMenuBar.app"
BIN_NAME="SymbolMenuBar"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "Compiling Swift sources..."
swiftc -O -parse-as-library \
  Sources/main.swift \
  Sources/Model.swift \
  Sources/Descriptions.swift \
  Sources/PanelExtras.swift \
  Sources/PasteController.swift \
  Sources/AppDelegate.swift \
  Sources/PanelView.swift \
  Sources/Theme.swift \
  -o "$APP/Contents/MacOS/$BIN_NAME" \
  -framework AppKit \
  -framework SwiftUI \
  -framework ApplicationServices \
  -framework QuartzCore

cp SymbolSalad.json "$APP/Contents/Resources/SymbolSalad.json"
# Hover descriptions live beside the library, and are optional at runtime:
# SymbolDescriptions.load() degrades to "no descriptions" if this is absent.
# Regenerate with: python3 make_descriptions.py
if [ -f SymbolDescriptions.json ]; then
  cp SymbolDescriptions.json "$APP/Contents/Resources/SymbolDescriptions.json"
fi

# Bundled pixel font (Pixelify Sans, SIL OFL 1.1 — see Fonts/OFL.txt).
# Registered at launch via ATSApplicationFontsPath; the app falls back to
# system fonts if the files are missing, so this can never break the build.
mkdir -p "$APP/Contents/Resources/PixelFont"
cp Fonts/PixelifySans-400.ttf Fonts/PixelifySans-700.ttf "$APP/Contents/Resources/PixelFont/"

cat > "$APP/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>Symbol Menu Bar</string>
    <key>CFBundleDisplayName</key>
    <string>Symbol Salad</string>
    <key>CFBundleIdentifier</key>
    <string>com.theolocke.symbolmenubar</string>
    <key>CFBundleExecutable</key>
    <string>SymbolMenuBar</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>ATSApplicationFontsPath</key>
    <string>PixelFont</string>
</dict>
</plist>
PLIST

echo "Built: $APP"