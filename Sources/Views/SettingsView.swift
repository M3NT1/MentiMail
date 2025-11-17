import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var emailManager: EmailManager
    
    var body: some View {
        TabView {
            AccountsSettingsView()
                .tabItem {
                    Label("Fiókok", systemImage: "person.circle")
                }
            
            GeneralSettingsView()
                .tabItem {
                    Label("Általános", systemImage: "gearshape")
                }
            
            SmartFoldersSettingsView()
                .tabItem {
                    Label("Intelligens mappák", systemImage: "folder.badge.gearshape")
                }
        }
        .frame(width: 600, height: 500)
    }
}

// MARK: - General Settings

struct GeneralSettingsView: View {
    @EnvironmentObject var appState: AppState
    @AppStorage("defaultSnoozeTime") private var defaultSnoozeTime = 60
    @AppStorage("autoArchiveRead") private var autoArchiveRead = false
    @AppStorage("showNotifications") private var showNotifications = true
    
    var body: some View {
        Form {
            Section("Zero Inbox") {
                Toggle("Alapértelmezett mód", isOn: $appState.isZeroInboxMode)
                Toggle("Olvasott emailek automatikus archiválása", isOn: $autoArchiveRead)
            }
            
            Section("Értesítések") {
                Toggle("Új email értesítések", isOn: $showNotifications)
            }
            
            Section("Snooze") {
                Picker("Alapértelmezett snooze idő:", selection: $defaultSnoozeTime) {
                    Text("30 perc").tag(30)
                    Text("1 óra").tag(60)
                    Text("3 óra").tag(180)
                    Text("Holnap reggel").tag(1440)
                }
            }
        }
        .padding()
    }
}

// MARK: - Accounts Settings

struct AccountsSettingsView: View {
    @EnvironmentObject var emailManager: EmailManager
    @State private var showingAddAccount = false
    
    var body: some View {
        VStack {
            List {
                ForEach(emailManager.accounts) { account in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(account.name)
                                .font(.headline)
                            Text(account.emailAddress)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(account.accountType.rawValue)
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.accentColor.opacity(0.2))
                                .foregroundColor(.accentColor)
                                .clipShape(Capsule())
                        }
                        
                        Spacer()
                        
                        Button("Törlés", role: .destructive) {
                            emailManager.removeAccount(account)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            
            Button(action: { showingAddAccount = true }) {
                Label("Fiók hozzáadása", systemImage: "plus.circle")
            }
            .padding()
        }
        .sheet(isPresented: $showingAddAccount) {
            AddAccountView()
        }
    }
}

// MARK: - Smart Folders Settings

struct SmartFoldersSettingsView: View {
    @EnvironmentObject var emailManager: EmailManager
    @State private var showingAddFolder = false
    
    var body: some View {
        VStack {
            List {
                ForEach(emailManager.smartFolders) { folder in
                    HStack {
                        Image(systemName: folder.iconName)
                            .foregroundColor(Color(folder.color))
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(folder.name)
                                .font(.headline)
                            Text("\(folder.rules.count) szabály")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Button("Törlés", role: .destructive) {
                            emailManager.deleteSmartFolder(folder)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            
            Button(action: { showingAddFolder = true }) {
                Label("Új intelligens mappa", systemImage: "plus.circle")
            }
            .padding()
        }
        .sheet(isPresented: $showingAddFolder) {
            AddSmartFolderView()
        }
    }
}
