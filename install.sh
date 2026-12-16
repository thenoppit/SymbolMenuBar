#!/bin/bash
# Install / uninstall the login item (per-user LaunchAgent).
# The app is installed into ~/Applications so it works even when the
# USB stick is not plugged in.
set -euo pipefail

cd "$(dirname "$0")"

LABEL="com.theolocke.symbolmenubar"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
APP="$HOME/Applications/SymbolMenuBar.app"
BIN="$APP/Contents/MacOS/SymbolMenuBar"

case "${1:-install}" in
  install)
    BUILD_APP="$PWD/SymbolMenuBar.app"
    if [ -d "$BUILD_APP" ]; then
      rm -rf "$APP"
      cp -R "$BUILD_APP" "$APP"
      echo "Installed app: $APP"
    elif [ ! -f "$BIN" ]; then
      echo "Error: no build found at $BUILD_APP and $BIN not found. Run ./build.sh first." >&2
      exit 1
    fi
    mkdir -p "$HOME/Library/LaunchAgents"
    cat > "$PLIST" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>$BIN</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
    <key>ProcessType</key>
    <string>Interactive</string>
</dict>
</plist>
PLIST
    launchctl unload "$PLIST" 2>/dev/null || true
    launchctl load "$PLIST"
    echo "Installed and loaded: $PLIST"
    echo "The app will launch at login from $APP"
    ;;
  uninstall)
    launchctl unload "$PLIST" 2>/dev/null || true
    rm -f "$PLIST"
    echo "Removed: $PLIST"
    echo "Note: the app in $APP was left in place; delete it manually if you want it gone."
    ;;
  *)
    echo "Usage: $0 [install|uninstall]" >&2
    exit 1
    ;;
esac
