# Symbol Menu Bar (Symbol Salad)

A menu bar (status item) app that gives one-click access to the full symbol library from
https://symbolsalad.com/ — subscripts, superscripts, Greek letters, maths operators, arrows,
fractions, punctuation, and everything else on the site — with no accounts, no telemetry, no
network access at runtime, no ads.

No Xcode required: built with the Command Line Tools `swiftc` toolchain.

## Features

- Lives in the menu bar (`∑` icon). No Dock icon (`LSUIElement` / `.accessory` activation policy).
- Click the menu bar icon → a popover attached to the icon opens with ALL 2,281 symbols from
  symbolsalad.com, organised into one collapsible "dropdown" section per category.
  Superscript and Subscript are the prominent ★ sections (gradient mint tiles).
- Favourites: click the **star** on any section header to mark it a favourite — favourited
  sections move to the top of the list, persisted between launches.
- Each symbol is a large, well-spaced tile with hover states, a keyboard focus ring, and a tooltip
  showing the Unicode point if the character is invisible.
- Click a symbol: it is copied to the clipboard, then a synthetic `Cmd+V` is sent to the app
  you were using (popover closes, target app regains focus, then the keystroke is posted).
- If the app lacks **Accessibility permission**, the symbol is still copied to the clipboard and
  the header pill shows "clipboard only". The pill shows the live state at a glance
  ("paste ready" green / "clipboard only" amber) — no in-panel warning banner.
- Keyboard-friendly: arrow keys move across the symbol grid, `Enter` pastes, `Escape` closes the popover.
- The app runs in the background indefinitely — there is intentionally no Quit button, no ⌘Q and no
  right-click Quit menu. To stop it, use Force Quit from the Dock, or
  `launchctl unload ~/Library/LaunchAgents/com.theolocke.symbolmenubar.plist`.

![Symbol Menu Bar](image.png)

## Build & install

```sh
cd /Volumes/LLM_FREE/SymbolMenuBar   # or the cloned repo location
./build.sh    # compiles SymbolMenuBar.app into the repo folder
./install.sh  # copies the .app into ~/Applications/SymbolMenuBar.app and installs the login item
```

- The app is installed into `~/Applications` so it works even when the USB stick is unplugged —
  re-run `./install.sh` after every rebuild to refresh the installed copy.
- `./install.sh uninstall` removes the login item
  (`~/Library/LaunchAgents/com.theolocke.symbolmenubar.plist`); the `~/Applications/SymbolMenuBar.app`
  copy is left in place.

## Login auto-start (LaunchAgent)

Installed and loaded via `./install.sh`. Per-user LaunchAgent at
`~/Library/LaunchAgents/com.theolocke.symbolmenubar.plist` with `RunAtLoad = true`,
`ProgramArguments` → `~/Applications/SymbolMenuBar.app/Contents/MacOS/SymbolMenuBar`.
No system-wide LaunchDaemon.

## Accessibility permission (auto-paste)

Clicking a symbol always copies it to the clipboard. To auto-paste with a synthetic `Cmd+V`,
allow the app under **System Settings → Privacy & Security → Accessibility**:

1. Toggle **Symbol Menu Bar** on (or re-add `~/Applications/SymbolMenuBar.app` via the `+` button).
2. Restart the app (`launchctl unload ~/Library/LaunchAgents/com.theolocke.symbolmenubar.plist && launchctl load ~/Library/LaunchAgents/com.theolocke.symbolmenubar.plist`)
   if the pill still shows "clipboard only".

The header pill shows the live state ("paste ready" green / "clipboard only" amber).
Note: the grant is tied to the app at its install path — grant it for the
`~/Applications/SymbolMenuBar.app` copy, not the one on the USB stick.

## Data

`SymbolSalad.json` is the source of truth (25 categories, 2,281 symbols, extracted from
symbolsalad.com on 2026-12-15). Edit it to add/remove symbols — the popover reads it at startup.
Symbols that are invisible on the page (e.g. zero-width space U+200B, combining marks) are kept
and shown with an "(invisible)" caption.

## Repository layout (for GitHub)

```
Sources/        — Swift sources (main, AppDelegate, PanelView, Model, PasteController)
SymbolSalad.json
build.sh, install.sh — build & login-item scripts
README.md
```

The repo deliberately does NOT ship a built `.app` (see `.gitignore`) — build it locally.

## What was verified (2026-12-15)

- Builds cleanly with `swiftc`.
- App launches via launchd and stays in the menu bar.
- Copy-to-clipboard verified headlessly.
- Accessibility trust state is read at runtime and shown live in the popover header.
- Not verified: full GUI interaction (popover open animation, star toggles, keyboard flow,
  actual Cmd+V posting) — desktop automation was unavailable in this session. Trust this
  before relying on paste.
- Login startup verified structurally (plist valid, agent loaded, app running). A full
  logout/login reboot has not been performed.
