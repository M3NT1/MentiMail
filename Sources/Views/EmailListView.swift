import SwiftUI

struct EmailListView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var emailManager: EmailManager
    @Binding var selectedEmail: EmailMessage?
    
    @State private var sortOrder: SortOrder = .dateDescending
    
    var filteredEmails: [EmailMessage] {
        var emails: [EmailMessage]
        
        // Filter by priority if selected
        if let priority = appState.selectedPriority {
            emails = emailManager.emails.filter { $0.priority == priority }
        }
        // Filter by smart folder if selected
        else if let smartFolder = appState.selectedSmartFolder {
            emails = emailManager.emailsForSmartFolder(smartFolder)
        }
        // Otherwise use normal folder filtering
        else {
            emails = emailManager.filteredEmails(
                for: appState.selectedAccount,
                folder: appState.selectedFolder,
                searchQuery: appState.searchQuery,
                zeroInboxMode: appState.isZeroInboxMode
            )
            return emails
        }
        
        // Apply zero inbox mode
        if appState.isZeroInboxMode {
            emails = emails.filter { !$0.isArchived }
        }
        
        // Apply search
        if !appState.searchQuery.isEmpty {
            let query = appState.searchQuery.lowercased()
            emails = emails.filter {
                $0.subject.lowercased().contains(query) ||
                $0.body.lowercased().contains(query) ||
                $0.sender.address.lowercased().contains(query)
            }
        }
        
        // Filter snoozed
        emails = emails.filter { !$0.isSnoozed }
        
        return emails.sorted { $0.date > $1.date }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack {
                // Zero Inbox Toggle
                Toggle(isOn: $appState.isZeroInboxMode) {
                    HStack(spacing: 4) {
                        Image(systemName: "tray")
                        Text("Zero Inbox")
                    }
                }
                .toggleStyle(.button)
                .buttonStyle(.bordered)
                
                Spacer()
                
                // Search
                TextField("Keresés...", text: $appState.searchQuery)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
                
                // Sort Menu
                Menu {
                    Button("Dátum (új → régi)") { sortOrder = .dateDescending }
                    Button("Dátum (régi → új)") { sortOrder = .dateAscending }
                    Button("Feladó") { sortOrder = .sender }
                    Button("Prioritás") { sortOrder = .priority }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }
                .menuStyle(.borderlessButton)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // Email List
            if emailManager.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filteredEmails.isEmpty {
                EmptyListView()
            } else {
                List(filteredEmails, selection: $selectedEmail) { email in
                    EmailRow(email: email)
                        .tag(email)
                        .contextMenu {
                            EmailContextMenu(email: email)
                        }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(navigationTitle)
    }
    
    private var navigationTitle: String {
        if let priority = appState.selectedPriority {
            return priority.rawValue
        }
        if let smartFolder = appState.selectedSmartFolder {
            return smartFolder.name
        }
        if let folder = appState.selectedFolder {
            return folder.rawValue
        }
        return "Emailek"
    }
}

// MARK: - Email Row

struct EmailRow: View {
    let email: EmailMessage
    @EnvironmentObject var emailManager: EmailManager
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Priority Indicator
            Circle()
                .fill(email.priority != .none ? Color(email.priority.color) : Color.clear)
                .frame(width: 8, height: 8)
                .padding(.top, 6)
            
            VStack(alignment: .leading, spacing: 4) {
                // Sender & Date
                HStack {
                    Text(email.sender.displayName)
                        .font(.subheadline)
                        .fontWeight(email.isRead ? .regular : .bold)
                    
                    Spacer()
                    
                    Text(email.date, style: .relative)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                // Subject
                Text(email.subject)
                    .font(.body)
                    .fontWeight(email.isRead ? .regular : .semibold)
                    .lineLimit(1)
                
                // Preview
                Text(email.previewText)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                
                // Tags & Indicators
                HStack(spacing: 8) {
                    // Priority Tag
                    if email.priority != .none {
                        TagView(
                            text: email.priority.rawValue,
                            color: email.priority.color
                        )
                    }
                    
                    // Snoozed
                    if let snoozedUntil = email.snoozedUntil, snoozedUntil > Date() {
                        TagView(
                            text: "Snooze",
                            color: "purple",
                            icon: "clock.fill"
                        )
                    }
                    
                    // Attachments
                    if !email.attachments.isEmpty {
                        Image(systemName: "paperclip")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    // Flagged
                    if email.isFlagged {
                        Image(systemName: "flag.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Tag View

struct TagView: View {
    let text: String
    let color: String
    var icon: String? = nil
    
    var body: some View {
        HStack(spacing: 4) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 9))
            }
            Text(text)
                .font(.system(size: 10, weight: .medium))
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Color(color).opacity(0.2))
        .foregroundColor(Color(color))
        .clipShape(Capsule())
    }
}

// MARK: - Empty List View

struct EmptyListView: View {
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: appState.isZeroInboxMode ? "checkmark.circle" : "tray")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            
            Text(appState.isZeroInboxMode ? "Zero Inbox elérve! 🎉" : "Nincs email")
                .font(.title2)
                .foregroundColor(.secondary)
            
            if appState.isZeroInboxMode {
                Text("Minden email feldolgozva")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Email Context Menu

struct EmailContextMenu: View {
    let email: EmailMessage
    @EnvironmentObject var emailManager: EmailManager
    
    var body: some View {
        Button("Megjelölés olvasottként") {
            emailManager.markAsRead(email)
        }
        
        Divider()
        
        Menu("Prioritás") {
            ForEach(EmailPriority.allCases, id: \.self) { priority in
                Button(priority.rawValue) {
                    emailManager.setPriority(priority, for: email)
                }
            }
        }
        
        Menu("Snooze") {
            Button("1 óra") {
                emailManager.snoozeEmail(email, until: Date().addingTimeInterval(3600))
            }
            Button("3 óra") {
                emailManager.snoozeEmail(email, until: Date().addingTimeInterval(3600 * 3))
            }
            Button("Holnap reggel") {
                let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date())!
                let morning = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: tomorrow)!
                emailManager.snoozeEmail(email, until: morning)
            }
        }
        
        Divider()
        
        Button("Archiválás") {
            emailManager.archiveEmail(email)
        }
        
        Button("Törlés", role: .destructive) {
            emailManager.deleteEmail(email)
        }
    }
}

// MARK: - Sort Order

enum SortOrder {
    case dateDescending
    case dateAscending
    case sender
    case priority
}
