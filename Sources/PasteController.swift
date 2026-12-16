import AppKit
import ApplicationServices
import CoreGraphics

enum PasteController {

    /// True when the app (and its enclosing process) is trusted for Accessibility (needed for keystrokes).
    static func isTrusted() -> Bool {
        AXIsProcessTrusted()
    }

    /// Puts the symbol on the clipboard. Returns true on success.
    @discardableResult
    static func copy(_ symbol: String) -> Bool {
        let pb = NSPasteboard.general
        pb.clearContents()
        return pb.setString(symbol, forType: .string)
    }

    /// Posts a synthetic Cmd+V keystroke to the frontmost app.
    /// Only call this when isTrusted() is true.
    static func postCmdV() {
        guard let src = CGEventSource(stateID: .combinedSessionState) else { return }
        let keyCode: CGKeyCode = 9 // "V"
        let down = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: true)
        let up = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }

    /// Opens System Settings > Privacy & Security > Accessibility.
    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
