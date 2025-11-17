import Foundation
import Combine
import AppKit

// MARK: - Sync Status

enum SyncStatus {
    case idle
    case syncing(account: String, progress: String)
    case success(account: String, count: Int)
    case error(account: String, message: String)
}

struct SyncLogEntry: Identifiable {
    let id = UUID()
    let timestamp: Date
    let level: LogLevel
    let account: String
    let message: String
    
    enum LogLevel {
        case info, warning, error
        
        var icon: String {
            switch self {
            case .info: return "ℹ️"
            case .warning: return "⚠️"
            case .error: return "❌"
            }
        }
    }
}

class EmailManager: ObservableObject {
    @Published var accounts: [EmailAccount] = []
    @Published var emails: [EmailMessage] = []
    @Published var smartFolders: [SmartFolder] = []
    @Published var isLoading: Bool = false
    @Published var error: Error?
    @Published var syncStatus: SyncStatus = .idle
    @Published var syncLogs: [SyncLogEntry] = []
    @Published var isDebugLoggingEnabled: Bool = false
    
    private var cancellables = Set<AnyCancellable>()
    private let storageManager = StorageManager.shared
    private let keychainManager = KeychainManager.shared
    private var debugLogFileHandle: FileHandle?
    private var debugLogFilePath: String?
    
    private var exchangeService: CurlExchangeService?
    private var gmailService: GmailService?
    
    init() {
        loadAccounts()
        loadSmartFolders()
        // setupMockData() // DISABLED - using real accounts now
        setupDebugLogging()
    }
    
    deinit {
        closeDebugLog()
    }
    
    // MARK: - Debug Logging
    
    private func setupDebugLogging() {
        // Create log file in app's support directory
        if let supportDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let appSupportDir = supportDir.appendingPathComponent("MentiMail", isDirectory: true)
            try? FileManager.default.createDirectory(at: appSupportDir, withIntermediateDirectories: true)
            
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
            let timestamp = dateFormatter.string(from: Date())
            
            let logFile = appSupportDir.appendingPathComponent("debug_\(timestamp).log")
            debugLogFilePath = logFile.path
            
            // Create log file
            FileManager.default.createFile(atPath: logFile.path, contents: nil)
            debugLogFileHandle = FileHandle(forWritingAtPath: logFile.path)
            
            writeDebugLog("=== MentiMail Debug Log Started ===")
            writeDebugLog("Timestamp: \(Date())")
            writeDebugLog("Log file: \(logFile.path)")
            writeDebugLog("=====================================\n")
        }
    }
    
    private func closeDebugLog() {
        writeDebugLog("\n=== MentiMail Debug Log Ended ===")
        writeDebugLog("Timestamp: \(Date())")
        try? debugLogFileHandle?.close()
    }
    
    func writeDebugLog(_ message: String) {
        guard isDebugLoggingEnabled else { return }
        
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        let logMessage = "[\(timestamp)] \(message)\n"
        
        // Write to file
        if let data = logMessage.data(using: .utf8) {
            debugLogFileHandle?.write(data)
        }
        
        // Also print to console for Xcode debugging
        print(logMessage, terminator: "")
    }
    
    func toggleDebugLogging() {
        isDebugLoggingEnabled.toggle()
        let message = "Debug logging \(isDebugLoggingEnabled ? "bekapcsolva" : "kikapcsolva")"
        
        // Write directly to debug log (not via addLog to avoid duplication)
        writeDebugLog("Debug logging \(isDebugLoggingEnabled ? "ENABLED" : "DISABLED")")
        
        // Add to UI log
        let entry = SyncLogEntry(timestamp: Date(), level: .info, account: "System", message: message)
        DispatchQueue.main.async {
            self.syncLogs.insert(entry, at: 0)
            if self.syncLogs.count > 100 {
                self.syncLogs.removeLast()
            }
        }
    }
    
    func openDebugLogFile() {
        guard let path = debugLogFilePath else { return }
        NSWorkspace.shared.selectFile(path, inFileViewerRootedAtPath: "")
    }
    
    // MARK: - Logging
    
    private func addLog(_ message: String, level: SyncLogEntry.LogLevel = .info, account: String = "System") {
        let entry = SyncLogEntry(timestamp: Date(), level: level, account: account, message: message)
        DispatchQueue.main.async {
            self.syncLogs.insert(entry, at: 0)
            // Keep only last 100 entries
            if self.syncLogs.count > 100 {
                self.syncLogs.removeLast()
            }
        }
        
        // Also write to debug log
        writeDebugLog("[\(level.icon)] [\(account)] \(message)")
    }
    
    func clearLogs() {
        syncLogs.removeAll()
    }
    
    // MARK: - Account Management
    
    func loadAccounts() {
        accounts = storageManager.loadAccounts()
    }
    
    func addAccount(_ account: EmailAccount, password: String) throws {
        addLog("Új fiók hozzáadása: \(account.emailAddress)", account: account.name)
        
        // Save credentials to Keychain
        do {
            try keychainManager.savePassword(password, for: account.emailAddress)
            addLog("Jelszó sikeresen mentve a Keychain-be", account: account.name)
        } catch {
            addLog("Hiba a jelszó mentésekor: \(error.localizedDescription)", level: .error, account: account.name)
            throw error
        }
        
        // Save account
        var updatedAccounts = accounts
        updatedAccounts.append(account)
        storageManager.saveAccounts(updatedAccounts)
        accounts = updatedAccounts
        
        addLog("Fiók sikeresen hozzáadva", account: account.name)
        
        // Initialize service
        initializeService(for: account)
    }
    
    func removeAccount(_ account: EmailAccount) {
        accounts.removeAll { $0.id == account.id }
        storageManager.saveAccounts(accounts)
        
        // Remove credentials
        try? keychainManager.deletePassword(for: account.emailAddress)
    }
    
    func updateAccount(_ account: EmailAccount) {
        if let index = accounts.firstIndex(where: { $0.id == account.id }) {
            accounts[index] = account
            storageManager.saveAccounts(accounts)
            addLog("Fiók frissítve: \(account.emailAddress)", account: account.name)
        }
    }
    
    // MARK: - Email Operations
    
    func fetchEmails(for account: EmailAccount) {
        isLoading = true
        syncStatus = .syncing(account: account.name, progress: "Kapcsolódás...")
        addLog("Szinkronizálás indítása", account: account.name)
        
        switch account.accountType {
        case .exchange:
            fetchExchangeEmails(for: account)
        case .gmail:
            fetchGmailEmails(for: account)
        }
    }
    
    private func fetchExchangeEmails(for account: EmailAccount) {
        addLog("Exchange szerver csatlakozás: \(account.exchangeServer ?? "N/A")", account: account.name)
        
        // Get password from keychain
        addLog("🔑 Jelszó lekérése Keychain-ből: \(account.emailAddress)", account: account.name)
        
        do {
            let password = try keychainManager.getPassword(for: account.emailAddress)
            addLog("✅ Jelszó sikeresen lekérve (\(password.count) karakter)", account: account.name)
            
            addLog("Authentikáció megkezdése...", account: account.name)
            syncStatus = .syncing(account: account.name, progress: "Authentikáció...")
            
            // Initialize CURL-based Exchange service with native NTLM support
            let exchangeService = CurlExchangeService(account: account)
            self.exchangeService = exchangeService
            
            // Build proper username for NTLM authentication
            // NTLM requires DOMAIN\username format (NOT user@domain)
            let username: String
            if let domain = account.exchangeDomain, !domain.isEmpty,
               let user = account.exchangeUsername, !user.isEmpty {
                // NTLM standard format: DOMAIN\username
                username = "\(domain)\\\(user)"
                addLog("👤 Username formátum: CURL NTLM (DOMAIN\\username)", account: account.name)
            } else if let user = account.exchangeUsername, !user.isEmpty {
                username = user
                addLog("👤 Username formátum: plain username", account: account.name)
            } else {
                username = account.emailAddress
                addLog("👤 Username formátum: email (fallback)", account: account.name)
            }
            
            addLog("👤 Final username: \(username)", account: account.name)
            
            // Authenticate first
            exchangeService.authenticate(username: username, password: password) { logMessage, isError in
                DispatchQueue.main.async {
                    self.addLog(logMessage, level: isError ? .error : .info, account: account.name)
                }
            }
            .flatMap { success -> AnyPublisher<[EmailMessage], Error> in
                if success {
                    self.addLog("✅ Authentikáció sikeres", account: account.name)
                    self.syncStatus = .syncing(account: account.name, progress: "Emailek letöltése...")
                    self.addLog("📧 FetchEmails indítása ugyanazzal a username-mel...", account: account.name)
                    return exchangeService.fetchEmails(folder: .inbox, password: password)
                } else {
                    return Fail(error: ExchangeError.authenticationFailed).eraseToAnyPublisher()
                }
            }
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    guard let self = self else { return }
                    
                    switch completion {
                    case .finished:
                        break
                    case .failure(let error):
                        self.addLog("❌ Hiba: \(error.localizedDescription)", level: .error, account: account.name)
                        self.syncStatus = .error(account: account.name, message: error.localizedDescription)
                        self.isLoading = false
                    }
                },
                receiveValue: { [weak self] fetchedEmails in
                    guard let self = self else { return }
                    
                    self.addLog("✅ \(fetchedEmails.count) email letöltve", account: account.name)
                    
                    // Deduplicate emails based on messageId
                    var allEmails = self.emails
                    var addedCount = 0
                    
                    for email in fetchedEmails {
                        // Check if email already exists by messageId (preferred) or by id
                        let isDuplicate: Bool
                        if let messageId = email.messageId, !messageId.isEmpty {
                            isDuplicate = allEmails.contains(where: { $0.messageId == messageId })
                        } else {
                            isDuplicate = allEmails.contains(where: { $0.id == email.id })
                        }
                        
                        if !isDuplicate {
                            allEmails.append(email)
                            addedCount += 1
                        }
                    }
                    
                    self.emails = allEmails
                    
                    // Log deduplication results
                    if addedCount < fetchedEmails.count {
                        self.addLog("ℹ️ \(fetchedEmails.count - addedCount) duplikált email kiszűrve", account: account.name)
                    }
                    self.addLog("📊 Összesen: \(allEmails.count) email", account: account.name)
                    
                    // Save to storage
                    self.storageManager.saveEmails(allEmails)
                    
                    self.syncStatus = .success(account: account.name, count: addedCount)
                    self.isLoading = false
                }
            )
            .store(in: &cancellables)
            
        } catch let error as KeychainError {
            addLog("❌ Keychain hiba: \(error.localizedDescription)", level: .error, account: account.name)
            addLog("💡 Status: \(error)", level: .error, account: account.name)
            DispatchQueue.main.async {
                self.syncStatus = .error(account: account.name, message: "Nincs mentett jelszó")
                self.isLoading = false
            }
        } catch {
            addLog("❌ Nem várt hiba: \(error.localizedDescription)", level: .error, account: account.name)
            DispatchQueue.main.async {
                self.syncStatus = .error(account: account.name, message: "Nincs mentett jelszó")
                self.isLoading = false
            }
        }
    }
    
    private func fetchGmailEmails(for account: EmailAccount) {
        addLog("Gmail OAuth2 authentikáció indítása", account: account.name)
        syncStatus = .syncing(account: account.name, progress: "OAuth2 authentikáció...")
        
        // TODO: Implement Gmail OAuth2
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            self.addLog("⚠️ FIGYELEM: Gmail integráció még nincs implementálva", level: .warning, account: account.name)
            self.addLog("OAuth2 flow szükséges - böngésző megnyitása...", account: account.name)
            self.syncStatus = .success(account: account.name, count: 0)
            self.isLoading = false
        }
    }
    
    func markAsRead(_ email: EmailMessage) {
        if let index = emails.firstIndex(where: { $0.id == email.id }) {
            emails[index].isRead = true
            storageManager.saveEmails(emails)
        }
    }
    
    func setPriority(_ priority: EmailPriority, for email: EmailMessage) {
        if let index = emails.firstIndex(where: { $0.id == email.id }) {
            emails[index].priority = priority
            storageManager.saveEmails(emails)
        }
    }
    
    func snoozeEmail(_ email: EmailMessage, until date: Date) {
        if let index = emails.firstIndex(where: { $0.id == email.id }) {
            emails[index].snoozedUntil = date
            storageManager.saveEmails(emails)
        }
    }
    
    func archiveEmail(_ email: EmailMessage) {
        if let index = emails.firstIndex(where: { $0.id == email.id }) {
            emails[index].isArchived = true
            emails[index].folder = .archive
            storageManager.saveEmails(emails)
        }
    }
    
    func deleteEmail(_ email: EmailMessage) {
        emails.removeAll { $0.id == email.id }
        storageManager.saveEmails(emails)
    }
    
    // MARK: - Smart Folders
    
    func loadSmartFolders() {
        smartFolders = storageManager.loadSmartFolders()
        
        // Add default smart folders if empty
        if smartFolders.isEmpty {
            createDefaultSmartFolders()
        }
    }
    
    private func createDefaultSmartFolders() {
        let urgentFolder = SmartFolder(
            name: "Sürgős emailek",
            rules: [
                FilterRule(field: .priority, condition: .equals, value: EmailPriority.azonnali.rawValue),
                FilterRule(field: .priority, condition: .equals, value: EmailPriority.surgos.rawValue)
            ],
            iconName: "exclamationmark.triangle.fill",
            color: "red"
        )
        
        let todoFolder = SmartFolder(
            name: "Teendők",
            rules: [
                FilterRule(field: .priority, condition: .equals, value: EmailPriority.todo.rawValue)
            ],
            iconName: "checkmark.circle.fill",
            color: "blue"
        )
        
        smartFolders = [urgentFolder, todoFolder]
        storageManager.saveSmartFolders(smartFolders)
    }
    
    func addSmartFolder(_ folder: SmartFolder) {
        smartFolders.append(folder)
        storageManager.saveSmartFolders(smartFolders)
    }
    
    func deleteSmartFolder(_ folder: SmartFolder) {
        smartFolders.removeAll { $0.id == folder.id }
        storageManager.saveSmartFolders(smartFolders)
    }
    
    func emailsForSmartFolder(_ folder: SmartFolder) -> [EmailMessage] {
        emails.filter { folder.matches(email: $0) }
    }
    
    // MARK: - Filtering
    
    func filteredEmails(
        for account: EmailAccount?,
        folder: EmailFolder?,
        searchQuery: String = "",
        zeroInboxMode: Bool = false
    ) -> [EmailMessage] {
        var filtered = emails
        
        // Filter by account
        if let account = account {
            filtered = filtered.filter { $0.accountId == account.id }
        }
        
        // Filter by folder
        if let folder = folder {
            filtered = filtered.filter { $0.folder == folder }
        }
        
        // Zero Inbox mode: hide archived emails
        if zeroInboxMode {
            filtered = filtered.filter { !$0.isArchived }
        }
        
        // Filter snoozed emails
        filtered = filtered.filter { !$0.isSnoozed }
        
        // Search
        if !searchQuery.isEmpty {
            let query = searchQuery.lowercased()
            filtered = filtered.filter {
                $0.subject.lowercased().contains(query) ||
                $0.body.lowercased().contains(query) ||
                $0.sender.address.lowercased().contains(query)
            }
        }
        
        return filtered.sorted { $0.date > $1.date }
    }
    
    // MARK: - Service Initialization
    
    private func initializeService(for account: EmailAccount) {
        switch account.accountType {
        case .exchange:
            exchangeService = CurlExchangeService(account: account)
        case .gmail:
            gmailService = GmailService(account: account)
        }
    }
    
    // MARK: - Mock Data (for testing)
    
    private func setupMockData() {
        let mockAccount = EmailAccount(
            name: "Test Account",
            emailAddress: "test@example.com",
            accountType: .gmail
        )
        
        accounts = [mockAccount]
        
        emails = [
            EmailMessage(
                accountId: mockAccount.id,
                subject: "Fontos megbeszélés holnap",
                sender: EmailAddress(name: "Nagy János", address: "janos@example.com"),
                recipients: [EmailAddress(address: mockAccount.emailAddress)],
                body: "Szeretnék holnap találkozni veled a projekttel kapcsolatban.",
                date: Date().addingTimeInterval(-3600),
                priority: .azonnali
            ),
            EmailMessage(
                accountId: mockAccount.id,
                subject: "Heti report",
                sender: EmailAddress(name: "Kovács Anna", address: "anna@example.com"),
                recipients: [EmailAddress(address: mockAccount.emailAddress)],
                body: "Mellékelem a heti jelentést.",
                date: Date().addingTimeInterval(-7200),
                isRead: true,
                priority: .info
            ),
            EmailMessage(
                accountId: mockAccount.id,
                subject: "Határidő közeleg",
                sender: EmailAddress(name: "Project Manager", address: "pm@example.com"),
                recipients: [EmailAddress(address: mockAccount.emailAddress)],
                body: "Ne feledd, hogy pénteken határidő van a feladatra!",
                date: Date().addingTimeInterval(-14400),
                priority: .surgos
            )
        ]
    }
}
