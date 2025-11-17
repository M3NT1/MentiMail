import Foundation

class StorageManager {
    static let shared = StorageManager()
    
    private let accountsKey = "saved_accounts"
    private let emailsKey = "saved_emails"
    private let smartFoldersKey = "smart_folders"
    
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    
    private init() {
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }
    
    // MARK: - Accounts
    
    func saveAccounts(_ accounts: [EmailAccount]) {
        if let data = try? encoder.encode(accounts) {
            UserDefaults.standard.set(data, forKey: accountsKey)
        }
    }
    
    func loadAccounts() -> [EmailAccount] {
        guard let data = UserDefaults.standard.data(forKey: accountsKey),
              let accounts = try? decoder.decode([EmailAccount].self, from: data) else {
            return []
        }
        return accounts
    }
    
    // MARK: - Emails
    
    func saveEmails(_ emails: [EmailMessage]) {
        if let data = try? encoder.encode(emails) {
            UserDefaults.standard.set(data, forKey: emailsKey)
        }
    }
    
    func loadEmails() -> [EmailMessage] {
        guard let data = UserDefaults.standard.data(forKey: emailsKey),
              let emails = try? decoder.decode([EmailMessage].self, from: data) else {
            return []
        }
        return emails
    }
    
    // MARK: - Smart Folders
    
    func saveSmartFolders(_ folders: [SmartFolder]) {
        if let data = try? encoder.encode(folders) {
            UserDefaults.standard.set(data, forKey: smartFoldersKey)
        }
    }
    
    func loadSmartFolders() -> [SmartFolder] {
        guard let data = UserDefaults.standard.data(forKey: smartFoldersKey),
              let folders = try? decoder.decode([SmartFolder].self, from: data) else {
            return []
        }
        return folders
    }
    
    // MARK: - Clear All Data
    
    func clearAllData() {
        UserDefaults.standard.removeObject(forKey: accountsKey)
        UserDefaults.standard.removeObject(forKey: emailsKey)
        UserDefaults.standard.removeObject(forKey: smartFoldersKey)
    }
}
