import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var emailManager: EmailManager
    @State private var selectedEmail: EmailMessage?
    
    var body: some View {
        VStack(spacing: 0) {
            NavigationSplitView {
                // Sidebar - Accounts & Folders
                SidebarView(selectedEmail: $selectedEmail)
            } content: {
                // Email List
                EmailListView(selectedEmail: $selectedEmail)
            } detail: {
                // Email Detail
                if let email = selectedEmail {
                    EmailDetailView(email: email)
                } else {
                    EmptyDetailView()
                }
            }
            .navigationSplitViewStyle(.balanced)
            
            Divider()
            
            // Status Bar
            StatusBarView()
                .environmentObject(emailManager)
        }
    }
}

// MARK: - Empty Detail View

struct EmptyDetailView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "envelope.open")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("Válassz egy emailt")
                .font(.title2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.controlBackgroundColor))
    }
}
