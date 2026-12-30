import AppKit
import SwiftUI

// MARK: - AppDelegate / orchestration

final class AppDelegate: NSObject, NSPopoverDelegate {

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var iconAnimator: IconAnimator!

    private(set) var targetApp: NSRunningApplication?

    private let contentSize = NSSize(width: 560, height: 640)

    // MARK: Setup

    func setup() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            // Pixel Σ — template image, auto-tinted, crisp at 1x/2x.
            // Frame 0 of the twinkle IS the resting glyph, so the icon
            // never changes size when the animation starts.
            button.image = PixelIcon.menuIcon(PixelIcon.sigmaTwinkle[0])
            button.title = ""
            button.toolTip = "Symbol Menu Bar — click to open"
            button.action = #selector(togglePopover(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp])
        }

        // Twinkle only while the panel is open: zero redraws, zero timers idle.
        iconAnimator = IconAnimator(
            button: statusItem.button,
            frames: PixelIcon.sigmaTwinkle.map { PixelIcon.menuIcon($0) },
            interval: 0.55
        )
        iconAnimator?.applyResting()

        buildPopover()
    }

    // MARK: Popover construction

    private func buildPopover() {
        popover = NSPopover()
        popover.behavior = .transient
        popover.contentSize = contentSize

        let view = SymbolPanelView(
            library: SymbolLibrary.load(),
            onClose: { [weak self] in self?.closePopover() },
            onPaste: { [weak self] symbol in self?.pasteIntoFocusedApp(symbol) }
        )
        popover.contentViewController = NSHostingController(rootView: view)
        popover.delegate = self
    }

    // MARK: Show / hide

    @objc private func togglePopover(_ sender: Any?) {
        if popover.isShown {
            closePopover()
        } else if let button = statusItem.button {
            let front = NSWorkspace.shared.frontmostApplication
            targetApp = (front == nil || front?.bundleIdentifier == Bundle.main.bundleIdentifier) ? nil : front
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
            iconAnimator?.start()
        }
    }

    private func closePopover() {
        guard popover.isShown else { return }
        popover.performClose(nil)
        iconAnimator?.applyResting()
    }

    // Transient popovers also close on an outside click, which never
    // routes through closePopover() — this is the single reliable stop.
    func popoverDidClose(_ notification: Notification) {
        iconAnimator?.applyResting()
    }

    // MARK: Paste flow (clipboard + synthetic Cmd+V into the previously focused app)

    func pasteIntoFocusedApp(_ symbol: String) {
        PasteController.copy(symbol)
        guard PasteController.isTrusted() else { return }
        let app = targetApp
        closePopover()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            app?.activate()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                PasteController.postCmdV()
            }
        }
    }
}
