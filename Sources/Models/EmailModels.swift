import Foundation

// MARK: - Email Account
struct EmailAccount: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var emailAddress: String
    var accountType: AccountType
    var isActive: Bool
    
    // Exchange specific
    var exchangeServer: String?
    var exchangeDomain: String?
    var exchangeUsername: String?
    
    init(
        id: UUID = UUID(),
        name: String,
        emailAddress: String,
        accountType: AccountType,
        isActive: Bool = true,
        exchangeServer: String? = nil,
        exchangeDomain: String? = nil,
        exchangeUsername: String? = nil
    ) {
        self.id = id
        self.name = name
        self.emailAddress = emailAddress
        self.accountType = accountType
        self.isActive = isActive
        self.exchangeServer = exchangeServer
        self.exchangeDomain = exchangeDomain
        self.exchangeUsername = exchangeUsername
    }
}

enum AccountType: String, Codable, CaseIterable {
    case exchange = "Exchange"
    case gmail = "Gmail"
    
    var iconName: String {
        switch self {
        case .exchange: return "building.2"
        case .gmail: return "envelope.circle"
        }
    }
}

// MARK: - Email Message
struct EmailMessage: Identifiable, Codable, Hashable {
    let id: UUID
    let accountId: UUID
    var messageId: String? // EWS ItemId or Internet Message-ID for deduplication
    var subject: String
    var sender: EmailAddress
    var recipients: [EmailAddress]
    var ccRecipients: [EmailAddress]
    var body: String
    var htmlBody: String?
    var date: Date
    var isRead: Bool
    var isFlagged: Bool
    var priority: EmailPriority
    var folder: EmailFolder
    var snoozedUntil: Date?
    var isArchived: Bool
    var attachments: [EmailAttachment]
    
    init(
        id: UUID = UUID(),
        accountId: UUID,
        messageId: String? = nil,
        subject: String,
        sender: EmailAddress,
        recipients: [EmailAddress],
        ccRecipients: [EmailAddress] = [],
        body: String,
        htmlBody: String? = nil,
        date: Date,
        isRead: Bool = false,
        isFlagged: Bool = false,
        priority: EmailPriority = .none,
        folder: EmailFolder = .inbox,
        snoozedUntil: Date? = nil,
        isArchived: Bool = false,
        attachments: [EmailAttachment] = []
    ) {
        self.id = id
        self.accountId = accountId
        self.messageId = messageId
        self.subject = subject
        self.sender = sender
        self.recipients = recipients
        self.ccRecipients = ccRecipients
        self.body = body
        self.htmlBody = htmlBody
        self.date = date
        self.isRead = isRead
        self.isFlagged = isFlagged
        self.priority = priority
        self.folder = folder
        self.snoozedUntil = snoozedUntil
        self.isArchived = isArchived
        self.attachments = attachments
    }
    
    var isUrgent: Bool {
        priority == .azonnali || priority == .surgos
    }
    
    var isSnoozed: Bool {
        guard let snoozedUntil = snoozedUntil else { return false }
        return snoozedUntil > Date()
    }
    
    /// Előnézeti szöveg a listához - HTML nélkül
    var previewText: String {
        if !body.isEmpty {
            // Ha van plain text body, azt használjuk
            let cleaned = body.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cleaned.isEmpty {
                return cleaned
            }
        }
        
        // Ha nincs plain text, próbáljuk meg a HTML-ből kivonni
        if let html = htmlBody, !html.isEmpty {
            return stripHTML(from: html)
        }
        
        return "Nincs tartalom"
    }
    
    /// HTML tagek eltávolítása egyszerű szöveg kinyeréséhez
    private func stripHTML(from html: String) -> String {
        var result = html
        
        // Távolítsuk el a style és script tageket tartalmukkal együtt
        result = result.replacingOccurrences(of: "<style[^>]*>[\\s\\S]*?</style>", with: "", options: .regularExpression)
        result = result.replacingOccurrences(of: "<script[^>]*>[\\s\\S]*?</script>", with: "", options: .regularExpression)
        
        // HTML tagek eltávolítása
        result = result.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        
        // HTML entitások dekódolása
        result = result.replacingOccurrences(of: "&nbsp;", with: " ")
        result = result.replacingOccurrences(of: "&amp;", with: "&")
        result = result.replacingOccurrences(of: "&lt;", with: "<")
        result = result.replacingOccurrences(of: "&gt;", with: ">")
        result = result.replacingOccurrences(of: "&quot;", with: "\"")
        result = result.replacingOccurrences(of: "&#39;", with: "'")
        
        // Whitespace tisztítás
        result = result.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        result = result.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return result
    }
}

// MARK: - Email Priority (TODO Tags)
enum EmailPriority: String, Codable, CaseIterable {
    case azonnali = "AZONNALI"  // Immediate
    case surgos = "SÜRGŐS"       // Urgent
    case fontos = "FONTOS"       // Important
    case todo = "TODO"
    case info = "INFO"
    case none = "Nincs"          // None
    
    var color: String {
        switch self {
        case .azonnali: return "red"
        case .surgos: return "orange"
        case .fontos: return "yellow"
        case .todo: return "blue"
        case .info: return "green"
        case .none: return "gray"
        }
    }
    
    var icon: String {
        switch self {
        case .azonnali: return "exclamationmark.3"
        case .surgos: return "exclamationmark.2"
        case .fontos: return "exclamationmark"
        case .todo: return "checkmark.circle"
        case .info: return "info.circle"
        case .none: return "circle"
        }
    }
    
    // Based on the Reddit productivity system
    var urgencyImportanceScore: (urgent: Int, important: Int) {
        switch self {
        case .azonnali: return (urgent: 3, important: 3) // Do now
        case .surgos: return (urgent: 3, important: 2)   // Do soon
        case .fontos: return (urgent: 2, important: 3)   // Schedule
        case .todo: return (urgent: 1, important: 2)     // Delegate/Plan
        case .info: return (urgent: 1, important: 1)     // Eliminate/Archive
        case .none: return (urgent: 0, important: 0)
        }
    }
}

// MARK: - Email Address
struct EmailAddress: Codable, Hashable {
    var name: String?
    var address: String
    
    var displayName: String {
        name ?? address
    }
}

// MARK: - Email Folder
enum EmailFolder: String, Codable, CaseIterable {
    case inbox = "Beérkezett"
    case sent = "Elküldött"
    case drafts = "Piszkozatok"
    case archive = "Archívum"
    case trash = "Kuka"
    case spam = "Spam"
    case custom = "Egyéni"
    
    var iconName: String {
        switch self {
        case .inbox: return "tray.and.arrow.down.fill"
        case .sent: return "paperplane.fill"
        case .drafts: return "doc.text"
        case .archive: return "archivebox.fill"
        case .trash: return "trash.fill"
        case .spam: return "xmark.bin.fill"
        case .custom: return "folder.fill"
        }
    }
}

// MARK: - Smart Folder
struct SmartFolder: Identifiable, Codable {
    let id: UUID
    var name: String
    var rules: [FilterRule]
    var iconName: String
    var color: String
    
    init(
        id: UUID = UUID(),
        name: String,
        rules: [FilterRule] = [],
        iconName: String = "folder.badge.gearshape",
        color: String = "blue"
    ) {
        self.id = id
        self.name = name
        self.rules = rules
        self.iconName = iconName
        self.color = color
    }
    
    func matches(email: EmailMessage) -> Bool {
        // All rules must match (AND logic)
        return rules.allSatisfy { $0.matches(email: email) }
    }
}

// MARK: - Filter Rule
struct FilterRule: Identifiable, Codable {
    let id: UUID
    var field: FilterField
    var condition: FilterCondition
    var value: String
    
    init(
        id: UUID = UUID(),
        field: FilterField,
        condition: FilterCondition,
        value: String
    ) {
        self.id = id
        self.field = field
        self.condition = condition
        self.value = value
    }
    
    func matches(email: EmailMessage) -> Bool {
        let fieldValue: String
        
        switch field {
        case .from:
            fieldValue = email.sender.address
        case .to:
            fieldValue = email.recipients.map { $0.address }.joined(separator: ",")
        case .subject:
            fieldValue = email.subject
        case .body:
            fieldValue = email.body
        case .priority:
            fieldValue = email.priority.rawValue
        }
        
        return condition.evaluate(fieldValue: fieldValue, ruleValue: value)
    }
}

enum FilterField: String, Codable, CaseIterable {
    case from = "Feladó"
    case to = "Címzett"
    case subject = "Tárgy"
    case body = "Tartalom"
    case priority = "Prioritás"
}

enum FilterCondition: String, Codable, CaseIterable {
    case contains = "Tartalmazza"
    case notContains = "Nem tartalmazza"
    case equals = "Egyenlő"
    case notEquals = "Nem egyenlő"
    case startsWith = "Ezzel kezdődik"
    case endsWith = "Ezzel végződik"
    
    func evaluate(fieldValue: String, ruleValue: String) -> Bool {
        let fieldLower = fieldValue.lowercased()
        let ruleLower = ruleValue.lowercased()
        
        switch self {
        case .contains:
            return fieldLower.contains(ruleLower)
        case .notContains:
            return !fieldLower.contains(ruleLower)
        case .equals:
            return fieldLower == ruleLower
        case .notEquals:
            return fieldLower != ruleLower
        case .startsWith:
            return fieldLower.hasPrefix(ruleLower)
        case .endsWith:
            return fieldLower.hasSuffix(ruleLower)
        }
    }
}

// MARK: - Email Attachment
struct EmailAttachment: Identifiable, Codable, Hashable {
    let id: UUID
    var filename: String
    var mimeType: String
    var size: Int64
    var data: Data?
    
    init(
        id: UUID = UUID(),
        filename: String,
        mimeType: String,
        size: Int64,
        data: Data? = nil
    ) {
        self.id = id
        self.filename = filename
        self.mimeType = mimeType
        self.size = size
        self.data = data
    }
    
    var formattedSize: String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: size)
    }
}
