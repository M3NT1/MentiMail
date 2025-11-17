import SwiftUI

struct StatusBarView: View {
    @EnvironmentObject var emailManager: EmailManager
    @State private var showLogDetails = false
    
    var body: some View {
        HStack(spacing: 12) {
            // Status indicator
            statusContent
            
            Spacer()
            
            // Action buttons
            if case .syncing = emailManager.syncStatus {
                ProgressView()
                    .scaleEffect(0.7)
                    .frame(width: 16, height: 16)
            }
            
            Button(action: { showLogDetails.toggle() }) {
                HStack(spacing: 4) {
                    Image(systemName: "doc.text.magnifyingglass")
                    Text("Részletek")
                }
            }
            .buttonStyle(.borderless)
            .foregroundColor(.secondary)
            
            if !emailManager.syncLogs.isEmpty {
                Button(action: { emailManager.clearLogs() }) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .foregroundColor(.secondary)
                .help("Naplók törlése")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(NSColor.windowBackgroundColor))
        .sheet(isPresented: $showLogDetails) {
            SyncLogView()
                .environmentObject(emailManager)
        }
    }
    
    @ViewBuilder
    private var statusContent: some View {
        switch emailManager.syncStatus {
        case .idle:
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.gray)
                    .frame(width: 8, height: 8)
                Text("Készen áll")
                    .font(.system(.caption))
                    .foregroundColor(.secondary)
            }
            
        case .syncing(let account, let progress):
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.blue)
                    .frame(width: 8, height: 8)
                    .overlay(
                        Circle()
                            .stroke(Color.blue.opacity(0.3), lineWidth: 2)
                            .scaleEffect(1.5)
                            .opacity(0.7)
                    )
                Text("\(account): \(progress)")
                    .font(.system(.caption))
                    .foregroundColor(.primary)
            }
            
        case .success(let account, let count):
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 8, height: 8)
                Text("\(account): \(count) email szinkronizálva")
                    .font(.system(.caption))
                    .foregroundColor(.secondary)
            }
            
        case .error(let account, let message):
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.red)
                    .frame(width: 8, height: 8)
                Text("\(account): ❌ \(message)")
                    .font(.system(.caption))
                    .foregroundColor(.red)
            }
        }
    }
}

// MARK: - Sync Log Detail View

struct SyncLogView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var emailManager: EmailManager
    @State private var showCopiedAlert = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Szinkronizálási napló")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Spacer()
                
                // Debug logging toggle
                Button(action: {
                    emailManager.toggleDebugLogging()
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: emailManager.isDebugLoggingEnabled ? "ant.fill" : "ant")
                        Text("Debug log")
                    }
                }
                .buttonStyle(.bordered)
                .tint(emailManager.isDebugLoggingEnabled ? .green : .gray)
                .help("Debug log fájlba írása")
                
                // Open debug log file
                if emailManager.isDebugLoggingEnabled {
                    Button(action: { emailManager.openDebugLogFile() }) {
                        Image(systemName: "folder")
                    }
                    .help("Debug log fájl megnyitása")
                }
                
                // Refresh sync
                Button(action: refreshSync) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text("Szinkronizálás")
                    }
                }
                .disabled(emailManager.isLoading)
                .help("Összes fiók újraszinkronizálása")
                
                Button(action: copyLogsToClipboard) {
                    HStack(spacing: 4) {
                        Image(systemName: showCopiedAlert ? "checkmark" : "doc.on.doc")
                        Text(showCopiedAlert ? "Másolva!" : "Másolás")
                    }
                }
                .disabled(emailManager.syncLogs.isEmpty)
                
                Button("Bezár") {
                    dismiss()
                }
                .keyboardShortcut(.escape)
            }
            .padding()
            
            Divider()
            
            // Log entries
            if emailManager.syncLogs.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "doc.text")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("Nincs megjeleníthető napló")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(emailManager.syncLogs) { entry in
                            LogEntryRow(entry: entry)
                            Divider()
                        }
                    }
                }
            }
        }
        .frame(width: 800, height: 500)
    }
    
    private func refreshSync() {
        for account in emailManager.accounts {
            emailManager.fetchEmails(for: account)
        }
    }
    
    private func copyLogsToClipboard() {
        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm:ss"
        
        let logText = emailManager.syncLogs.map { entry in
            let time = timeFormatter.string(from: entry.timestamp)
            let icon = entry.level.icon
            return "\(time)\t\(icon)\t\(entry.account)\t\(entry.message)"
        }.joined(separator: "\n")
        
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(logText, forType: .string)
        
        showCopiedAlert = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            showCopiedAlert = false
        }
    }
}

struct LogEntryRow: View {
    let entry: SyncLogEntry
    
    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Timestamp
            Text(timeFormatter.string(from: entry.timestamp))
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 70, alignment: .leading)
            
            // Level icon
            Text(entry.level.icon)
                .frame(width: 20)
            
            // Account
            Text(entry.account)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
                .frame(width: 120, alignment: .leading)
                .lineLimit(1)
            
            // Message
            Text(entry.message)
                .font(.caption)
                .foregroundColor(entry.level == .error ? .red : .primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(entry.level == .error ? Color.red.opacity(0.05) : Color.clear)
    }
}
