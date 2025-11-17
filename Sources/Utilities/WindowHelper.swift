import SwiftUI
import AppKit

// Helper to open SwiftUI views in separate NSWindow instead of sheet
// This solves TextField focus issues in sheets
class WindowHelper {
    static func openWindow<Content: View>(
        title: String,
        size: NSSize,
        @ViewBuilder content: () -> Content
    ) -> NSWindow {
        let hostingController = NSHostingController(rootView: content())
        
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        
        window.title = title
        window.contentViewController = hostingController
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        
        // CRITICAL: Make it accept keyboard input
        window.makeKey()
        window.makeFirstResponder(nil)
        
        return window
    }
}
