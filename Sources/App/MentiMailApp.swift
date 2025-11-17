import SwiftUI
import AppKit

@main
struct MentiMailApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var emailManager = EmailManager()
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(emailManager)
                .frame(minWidth: 1000, minHeight: 700)
        }
        .windowStyle(.hiddenTitleBar)
        .commands {
            MentiMailCommands()
        }
        
        Settings {
            SettingsView()
                .environmentObject(appState)
                .environmentObject(emailManager)
        }
    }
}

// CRITICAL: AppDelegate to force app activation and keyboard focus
class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // CRITICAL: Force the app to become active and accept keyboard input
        // This is essential for command-line launched apps on macOS 13+
        NSApp.setActivationPolicy(.regular)
        
        // Wait a tiny bit for windows to be created
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            // Activate the app, bringing it to front and enabling keyboard
            NSApp.activate(ignoringOtherApps: true)
            
            // Make sure all windows can receive keyboard events
            for window in NSApp.windows {
                window.makeKeyAndOrderFront(nil)
                window.makeKey()
                
                // CRITICAL: Accept keyboard events
                window.makeFirstResponder(window.contentView)
            }
        }
    }
    
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            for window in sender.windows {
                window.makeKeyAndOrderFront(nil)
            }
        }
        return true
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}

class AppState: ObservableObject {
    @Published var isZeroInboxMode: Bool = false
    @Published var selectedAccount: EmailAccount?
    @Published var selectedFolder: EmailFolder?
    @Published var selectedPriority: EmailPriority?
    @Published var selectedSmartFolder: SmartFolder?
    @Published var searchQuery: String = ""
    
    init() {
        loadSettings()
    }
    
    private func loadSettings() {
        // Load user preferences from UserDefaults
        isZeroInboxMode = UserDefaults.standard.bool(forKey: "zeroInboxMode")
    }
    
    func saveSettings() {
        UserDefaults.standard.set(isZeroInboxMode, forKey: "zeroInboxMode")
    }
    
    // Helper to clear all selections except one
    func selectFolder(_ folder: EmailFolder) {
        selectedFolder = folder
        selectedPriority = nil
        selectedSmartFolder = nil
    }
    
    func selectPriority(_ priority: EmailPriority) {
        selectedPriority = priority
        selectedFolder = nil
        selectedSmartFolder = nil
    }
    
    func selectSmartFolder(_ folder: SmartFolder) {
        selectedSmartFolder = folder
        selectedFolder = nil
        selectedPriority = nil
    }
}
