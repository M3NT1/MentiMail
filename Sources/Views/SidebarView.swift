import SwiftUI

struct SidebarView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var emailManager: EmailManager
    @Binding var selectedEmail: EmailMessage?
    @State private var showingAddAccount = false
    @State private var showingAddSmartFolder = false
    @State private var editingAccount: EmailAccount?
    
    var body: some View {
        List(selection: $appState.selectedFolder) {
            // Accounts Section
            Section("Fiókok") {
                ForEach(emailManager.accounts) { account in
                    AccountRow(account: account)
                        .contextMenu {
                            Button("Szinkronizálás") {
                                emailManager.fetchEmails(for: account)
                            }
                            Button("Szerkesztés") {
                                editingAccount = account
                            }
                            Divider()
                            Button("Törlés", role: .destructive) {
                                emailManager.removeAccount(account)
                            }
                        }
                }
                
                Button(action: { showingAddAccount = true }) {
                    Label("Fiók hozzáadása", systemImage: "plus.circle")
                }
            }
            
            // Standard Folders
            Section("Mappák") {
                ForEach(EmailFolder.allCases, id: \.self) { folder in
                    if folder != .custom {
                        FolderRow(
                            folder: folder,
                            count: folderCount(folder)
                        )
                        .tag(folder)
                        .onTapGesture {
                            appState.selectFolder(folder)
                            selectedEmail = nil
                        }
                    }
                }
            }
            
            // Smart Folders
            Section("Intelligens mappák") {
                ForEach(emailManager.smartFolders) { folder in
                    SmartFolderRow(
                        folder: folder,
                        count: emailManager.emailsForSmartFolder(folder).count
                    )
                    .onTapGesture {
                        appState.selectSmartFolder(folder)
                        selectedEmail = nil
                    }
                    .contextMenu {
                        Button("Szerkesztés") {
                            // TODO: Edit smart folder
                        }
                        Button("Törlés", role: .destructive) {
                            emailManager.deleteSmartFolder(folder)
                        }
                    }
                }
                
                Button(action: { showingAddSmartFolder = true }) {
                    Label("Új intelligens mappa", systemImage: "plus.circle")
                }
            }
            
            // Priority Quick Filters
            Section("Prioritás") {
                ForEach(EmailPriority.allCases.filter { $0 != .none }, id: \.self) { priority in
                    PriorityRow(priority: priority)
                        .onTapGesture {
                            appState.selectPriority(priority)
                            selectedEmail = nil
                        }
                }
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("MentiMail")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button(action: syncAllAccounts) {
                    Label("Szinkronizálás", systemImage: "arrow.triangle.2.circlepath")
                }
                .disabled(emailManager.isLoading)
                .help("Összes fiók szinkronizálása")
            }
            
            ToolbarItem(placement: .primaryAction) {
                Button(action: { /* Compose new email */ }) {
                    Image(systemName: "square.and.pencil")
                }
            }
        }
        .sheet(isPresented: $showingAddAccount) {
            AddAccountView()
        }
        .sheet(isPresented: $showingAddSmartFolder) {
            AddSmartFolderView()
        }
        .sheet(item: $editingAccount) { account in
            EditAccountView(account: account)
        }
        .onAppear {
            // Automatikus szinkronizálás indításkor
            if !emailManager.accounts.isEmpty {
                print("📧 [SidebarView] Auto-sync on appear...")
                syncAllAccounts()
            }
        }
    }
    
    private func syncAllAccounts() {
        for account in emailManager.accounts {
            emailManager.fetchEmails(for: account)
        }
    }
    
    private func folderCount(_ folder: EmailFolder) -> Int {
        let filtered = emailManager.filteredEmails(
            for: appState.selectedAccount,
            folder: folder,
            zeroInboxMode: appState.isZeroInboxMode
        )
        return filtered.count
    }
}

// MARK: - Account Row

struct AccountRow: View {
    let account: EmailAccount
    
    var body: some View {
        HStack {
            Image(systemName: account.accountType.iconName)
                .foregroundColor(.accentColor)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(account.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(account.emailAddress)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            if !account.isActive {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                    .font(.caption)
            }
        }
    }
}

// MARK: - Folder Row

struct FolderRow: View {
    let folder: EmailFolder
    let count: Int
    
    var body: some View {
        HStack {
            Image(systemName: folder.iconName)
                .foregroundColor(.accentColor)
            
            Text(folder.rawValue)
            
            Spacer()
            
            if count > 0 {
                Text("\(count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.2))
                    .clipShape(Capsule())
            }
        }
    }
}

// MARK: - Smart Folder Row

struct SmartFolderRow: View {
    let folder: SmartFolder
    let count: Int
    
    var body: some View {
        HStack {
            Image(systemName: folder.iconName)
                .foregroundColor(Color(folder.color))
            
            Text(folder.name)
            
            Spacer()
            
            if count > 0 {
                Text("\(count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.2))
                    .clipShape(Capsule())
            }
        }
    }
}

// MARK: - Priority Row

struct PriorityRow: View {
    let priority: EmailPriority
    @EnvironmentObject var emailManager: EmailManager
    
    var body: some View {
        HStack {
            Image(systemName: priority.icon)
                .foregroundColor(Color(priority.color))
            
            Text(priority.rawValue)
            
            Spacer()
            
            let count = emailManager.emails.filter { $0.priority == priority }.count
            if count > 0 {
                Text("\(count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.2))
                    .clipShape(Capsule())
            }
        }
    }
}
