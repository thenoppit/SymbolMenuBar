#!/bin/bash
# Install / uninstall the login item (per-user LaunchAgent).
# The app runs in place from this repo (~/Developer/SymbolMenuBar), like
# Timber and DailyTasks. Nothing is copied elsewhere, so ./install.sh can
# never drift from the binary the LaunchAgent actually points at.
set -euo pipefail

cd "$(dirname "$0")"

LABEL="com.theolocke.symbolmenubar"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
APP="$PWD/SymbolMenuBar.app"
BIN="$APP/Contents/MacOS/SymbolMenuBar"

case "${1:-install}" in
  install)
    if [ ! -f "$BIN" ]; then
      echo "Error: no build found at $BIN. Run ./build.sh first." >&2
      exit 1
    fi
    echo "Using app: $APP"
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
    <true/>
    <key>ThrottleInterval</key>
    <integer>10</integer>
    <key>ProcessType</key>
    <string>Interactive</string>
    <key>LimitLoadToSessionType</key>
    <string>Aqua</string>
</dict>
</plist>
PLIST
    launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null || true
    launchctl bootstrap "gui/$(id -u)" "$PLIST"
    echo "Installed and loaded: $PLIST"
    echo "The app launches at login and is kept running from $APP"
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
