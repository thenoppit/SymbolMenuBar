import AppKit
import SwiftUI

#if !HARNESS
//  The HARNESS compile condition (-D HARNESS) lets a headless render tool
//  build these sources and snapshot the panel for visual QA without
//  launching the real menu-bar app. Normal builds are unaffected.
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
#endif
