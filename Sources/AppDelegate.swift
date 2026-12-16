import AppKit
import SwiftUI

// MARK: - AppDelegate / orchestration

final class AppDelegate: NSObject {

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!

    private(set) var targetApp: NSRunningApplication?

    private let contentSize = NSSize(width: 560, height: 640)

    // MARK: Setup

    func setup() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            let img = NSImage(systemSymbolName: "sum", accessibilityDescription: "Symbol Menu Bar")
            img?.isTemplate = true
            button.image = img
            button.title = ""
            button.toolTip = "Symbol Menu Bar — click to open"
            button.action = #selector(togglePopover(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp])
        }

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
        }
    }

    private func closePopover() {
        guard popover.isShown else { return }
        popover.performClose(nil)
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
