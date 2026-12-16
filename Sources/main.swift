import AppKit
import SwiftUI

@main
struct SymbolMenuBarMain {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = AppDelegate()
        delegate.setup()
        app.run()
    }
}
