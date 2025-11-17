import Foundation
import Security

class KeychainManager {
    static let shared = KeychainManager()
    
    private init() {}
    
    // MARK: - Save Password
    
    func savePassword(_ password: String, for account: String) throws {
        guard let passwordData = password.data(using: .utf8) else {
            throw KeychainError.invalidData
        }
        
        // Check if password already exists
        if try passwordExists(for: account) {
            // Update existing
            try updatePassword(password, for: account)
            return
        }
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecAttrService as String: "MentiMail",
            kSecValueData as String: passwordData
        ]
        
        let status = SecItemAdd(query as CFDictionary, nil)
        
        guard status == errSecSuccess else {
            throw KeychainError.saveFailed(status)
        }
    }
    
    // MARK: - Retrieve Password
    
    func getPassword(for account: String) throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecAttrService as String: "MentiMail",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess else {
            throw KeychainError.retrieveFailed(status)
        }
        
        guard let passwordData = result as? Data,
              let password = String(data: passwordData, encoding: .utf8) else {
            throw KeychainError.invalidData
        }
        
        return password
    }
    
    // MARK: - Update Password
    
    private func updatePassword(_ password: String, for account: String) throws {
        guard let passwordData = password.data(using: .utf8) else {
            throw KeychainError.invalidData
        }
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecAttrService as String: "MentiMail"
        ]
        
        let attributes: [String: Any] = [
            kSecValueData as String: passwordData
        ]
        
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        
        guard status == errSecSuccess else {
            throw KeychainError.updateFailed(status)
        }
    }
    
    // MARK: - Delete Password
    
    func deletePassword(for account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecAttrService as String: "MentiMail"
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.deleteFailed(status)
        }
    }
    
    // MARK: - Check Existence
    
    private func passwordExists(for account: String) throws -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecAttrService as String: "MentiMail",
            kSecReturnData as String: false
        ]
        
        let status = SecItemCopyMatching(query as CFDictionary, nil)
        
        if status == errSecSuccess {
            return true
        } else if status == errSecItemNotFound {
            return false
        } else {
            throw KeychainError.retrieveFailed(status)
        }
    }
}

// MARK: - Keychain Errors

enum KeychainError: LocalizedError {
    case invalidData
    case saveFailed(OSStatus)
    case retrieveFailed(OSStatus)
    case updateFailed(OSStatus)
    case deleteFailed(OSStatus)
    
    var errorDescription: String? {
        switch self {
        case .invalidData:
            return "Érvénytelen adatformátum"
        case .saveFailed(let status):
            return "Mentés sikertelen (OSStatus: \(status), \(statusMessage(status)))"
        case .retrieveFailed(let status):
            return "Lekérés sikertelen (OSStatus: \(status), \(statusMessage(status)))"
        case .updateFailed(let status):
            return "Frissítés sikertelen (OSStatus: \(status), \(statusMessage(status)))"
        case .deleteFailed(let status):
            return "Törlés sikertelen (OSStatus: \(status), \(statusMessage(status)))"
        }
    }
    
    private func statusMessage(_ status: OSStatus) -> String {
        switch status {
        case errSecSuccess:
            return "Sikeres"
        case errSecItemNotFound:
            return "Elem nem található"
        case errSecDuplicateItem:
            return "Duplikált elem"
        case errSecAuthFailed:
            return "Authentikáció sikertelen"
        case errSecInteractionNotAllowed:
            return "Interakció nem engedélyezett"
        default:
            return "Ismeretlen hiba"
        }
    }
}
