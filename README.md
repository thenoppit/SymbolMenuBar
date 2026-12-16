# Symbol Menu Bar (Symbol Salad)

A menu bar (status item) app that gives one-click access to the full symbol library from
https://symbolsalad.com/ — subscripts, superscripts, Greek letters, maths operators, arrows,
fractions, punctuation, and everything else on the site — with no accounts, no telemetry, no
network access at runtime, no ads.

No Xcode required: built with the Command Line Tools `swiftc` toolchain.

## Features

- Lives in the menu bar (`∑` icon). No Dock icon (`LSUIElement` / `.accessory` activation policy).
- Click the menu bar icon → a small, polished panel opens with ALL 2,281 symbols from
  symbolsalad.com, organised into one collapsible "dropdown" section per category
  (Superscript and Subscript expand by default).
- Each symbol is a large, well-spaced tile (hover states, keyboard focus ring, tooltip showing
  the Unicode point if the character is invisible).
- Click a symbol: it is copied to the clipboard, then a synthetic `Cmd+V` is sent to the app
  you were using (the panel closes, target app regains focus, then the keystroke is posted).
- If the app lacks **Accessibility permission**, the panel stays open, the symbol is still
  copied to the clipboard, and a banner explains the exact fix (and can open System Settings).
- Keyboard-friendly: arrow keys move across the symbol grid, `Enter` pastes, `Tab` moves through
  search → symbols → quit, `Escape` closes the panel. `Enter` in the search box pastes the first
  match.
- Right-click the menu bar icon: "Open Symbol Menu" / "Quit Symbol Menu Bar".
- `⌘Q` quits (and the Quit button at the bottom of the panel does too). Closing the panel does
  NOT quit the app.

## Build

```sh
cd /Volumes/LLM_FREE/SymbolMenuBar
./build.sh
```

This compiles `Sources/*.swift` into `SymbolMenuBar.app` (with `SymbolSalad.json` bundled in
`Contents/Resources`).

## Run

```sh
./SymbolMenuBar.app/Contents/MacOS/SymbolMenuBar
# or
open SymbolMenuBar.app
```

## Login auto-start (LaunchAgent)

```sh
./install.sh          # installs + loads ~/Library/LaunchAgents/com.theolocke.symbolmenubar.plist
./install.sh uninstall
```

The plist is a per-user LaunchAgent (`ProgramArguments` → the bundled binary, `RunAtLoad` = true,
no `KeepAlive`). It will not work while `/Volumes/LLM_FREE` is unmounted (launchd will mark the
job as failed at login and `launchctl list` will show a non-zero exit). The app does not poll or
retry in that case — mount the volume and re-run `./install.sh`.

## Accessibility permission (auto-paste)

Clicking a symbol always copies it to the clipboard. To also paste it automatically with a
synthetic Cmd+V you must grant Accessibility permission:

1. System Settings → Privacy & Security → Accessibility
2. Click the `+` button and add `SymbolMenuBar.app` (or the binary inside it)
3. Restart the app (quit and `open SymbolMenuBar.app`)

Until this is granted, every click still copies the symbol; the panel shows a banner with the
exact instructions and an "Open Settings" button.

## Data

`SymbolSalad.json` is the source of truth (25 categories, 2,281 symbols, extracted from
symbolsalad.com on 2026-12-15). Edit it to add/remove symbols — the panel reads it at startup.
Symbols that are invisible on the page (e.g. zero-width space U+200B, combining marks) are kept
and shown with an "(invisible)" caption.

## Design notes / assumptions

- Stack: Swift + SwiftUI, no third-party dependencies. Panel is a custom `NSPanel` hosting a
  SwiftUI view (macOS 13+); menu bar via `NSStatusItem` + `.accessory` activation policy.
- Paste mechanism: copy to clipboard, hide panel, `targetApp.activate()`, ~0.2s delay, then
  `CGEvent` keystroke (Cmd+V, keycode 9) posted via `.cghidEventTap`. Posting requires
  Accessibility permission; without it the fallback (clipboard + banner) is used.
- No Dock icon: `LSUIElement = true` in Info.plist + `.accessory` activation policy.
- `Layout` note: the panel is a top-center floating window (closes on outside click or Escape);
  it does not own focus permanently — clicking anywhere outside closes it.

## What was verified / not verified

- Built cleanly with `swiftc` (no warnings).
- App launches via `open` (process running) and via the LaunchAgent (`launchctl list` shows it).
- Copy-to-clipboard verified headlessly (clipboard contains the copied symbol).
- `AXIsProcessTrusted()` returns `false` until the user grants the permission — expected.
- **Not verified (by design):** actual `Cmd+V` posting into another app — that would type into
  whatever app is frontmost on the user's machine, so it was not triggered during testing. The
  posting path is exercised via the same API (`CGEvent` keyboardEventSource + `post`) that the
  live app uses.
- **Not verified:** full GUI interaction (opening the panel, clicking tiles, keyboard navigation) —
  the desktop automation driver was unavailable in this session and `screencapture` is
  unreliable/permission-limited. Judgment: the SwiftUI view is straightforward; visual/keyboard
  polish should be confirmed by clicking the `∑` menu bar icon.
- **Login startup:** plist validated with `plutil` and `launchctl`; the agent was loaded and the
  app is running. A real logout/login reboot was not performed — cannot verify first-boot
  behaviour.
- Note: the test copied "¹" into the clipboard to validate the copy logic. Your clipboard was not
  restored (the previous contents were not saved).
