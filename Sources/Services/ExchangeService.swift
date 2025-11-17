import Foundation
import Combine

// MARK: - Exchange Web Services (EWS) Implementation
// Using SOAP/XML requests to Exchange Server
// Reference: https://learn.microsoft.com/en-us/exchange/client-developer/web-service-reference/

class ExchangeService: NSObject, URLSessionDelegate {
    private let account: EmailAccount
    private let config: ExchangeConfig
    private var cancellables = Set<AnyCancellable>()
    private var currentCredentials: (String, String)?
    private var onLog: ((String, Bool) -> Void)?
    private var authChallengeCount = 0
    private let maxAuthChallenges = 10 // SSL (2x) + NTLM multi-round (6x) = ~8 max
    
    // Dedicated session with delegate for NTLM/Negotiate auth
    private lazy var urlSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30 // Shorter for testing
        config.timeoutIntervalForResource = 60
        config.waitsForConnectivity = true
        return URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }()
    
    // EWS endpoint path
    private var ewsUrl: URL? {
        guard let server = account.exchangeServer else { return nil }
        let baseUrl = server.hasPrefix("http") ? server : "https://\(server)"
        return URL(string: "\(baseUrl)/EWS/Exchange.asmx")
    }
    
    init(account: EmailAccount) {
        self.account = account
        self.config = ExchangeConfig(
            serverUrl: account.exchangeServer ?? "",
            domain: account.exchangeDomain ?? "",
            username: account.emailAddress.components(separatedBy: "@").first ?? "",
            email: account.emailAddress
        )
        super.init()
    }
    
    // MARK: - URLSessionDelegate for NTLM Auth
    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        
        let authMethod = challenge.protectionSpace.authenticationMethod
        
        // Prevent infinite loop - limit auth challenges
        authChallengeCount += 1
        onLog?("🔐 Auth Challenge #\(authChallengeCount): \(authMethod)", authChallengeCount > maxAuthChallenges)
        
        if authChallengeCount > maxAuthChallenges {
            onLog?("❌ Túl sok auth challenge (\(authChallengeCount)) - leállítás", true)
            onLog?("💡 NTLM handshake sikertelen", true)
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        
        guard let credentials = currentCredentials else {
            onLog?("⚠️ Nincs credential tárolva", true)
            completionHandler(.performDefaultHandling, nil)
            return
        }
        
        // Handle server trust (SSL certificate) - accept for testing
        if authMethod == NSURLAuthenticationMethodServerTrust {
            onLog?("🔒 SSL tanúsítvány elfogadása", false)
            if let serverTrust = challenge.protectionSpace.serverTrust {
                let credential = URLCredential(trust: serverTrust)
                completionHandler(.useCredential, credential)
                return
            }
        }
        
        // Handle NTLM/Negotiate authentication - improved approach
        if authMethod == NSURLAuthenticationMethodNTLM ||
           authMethod == NSURLAuthenticationMethodNegotiate {
            
            onLog?("🔑 NTLM/Negotiate credential küldése", false)
            onLog?("👤 Username: \(credentials.0)", false)
            onLog?("🔢 Previous failure count: \(challenge.previousFailureCount)", false)
            
            // Important: Use challenge.sender to properly handle NTLM handshake
            let credential = URLCredential(user: credentials.0, password: credentials.1, persistence: .forSession)
            
            if let sender = challenge.sender {
                onLog?("✅ Challenge sender elérhető - proper NTLM handshake", false)
                sender.use(credential, for: challenge)
                completionHandler(.useCredential, credential)
            } else {
                onLog?("⚠️ Challenge sender nincs - fallback", true)
                completionHandler(.useCredential, credential)
            }
            
        } else if authMethod == NSURLAuthenticationMethodHTTPBasic {
            onLog?("🔑 Basic Auth credential küldése", false)
            let credential = URLCredential(user: credentials.0, password: credentials.1, persistence: .forSession)
            completionHandler(.useCredential, credential)
        } else {
            onLog?("⚠️ Ismeretlen auth method: \(authMethod)", true)
            completionHandler(.performDefaultHandling, nil)
        }
    }
    
    // MARK: - Authentication
    
    func authenticate(username: String, password: String, onLog: @escaping (String, Bool) -> Void) -> AnyPublisher<Bool, Error> {
        Future { [weak self] promise in
            guard let self = self, let url = self.ewsUrl else {
                onLog("❌ EWS URL konfigurálása sikertelen", true)
                promise(.failure(ExchangeError.invalidConfiguration))
                return
            }
            
            // Store credentials and logger for URLSessionDelegate
            self.currentCredentials = (username, password)
            self.onLog = onLog
            self.authChallengeCount = 0 // Reset counter for new request
            
            onLog("🔗 EWS URL: \(url.absoluteString)", false)
            onLog("👤 Felhasználónév: \(username)", false)
            onLog("🔐 Jelszó hossza: \(password.count) karakter", false)
            onLog("🔧 NTLM/Negotiate authentikáció (URLSession delegate)", false)
            
            // Test basic connectivity first
            if let host = url.host {
                onLog("🌐 Szerver elérhetőség tesztelése: \(host)", false)
            }
            
            // Test connection with a simple GetFolder request
            let soapRequest = self.createGetFolderRequest(folderId: "inbox")
            
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("text/xml; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.httpBody = soapRequest.data(using: .utf8)
            request.timeoutInterval = 30
            
            // NO Authorization header - let URLSession delegate handle NTLM
            onLog("📤 SOAP request küldése (NTLM delegate fog authentikálni)...", false)
            onLog("📋 Request mérete: \(soapRequest.count) byte", false)
            onLog("⏱️ Timeout: 30 másodperc", false)
            
            let startTime = Date()
            
            // Use our custom URLSession with delegate for NTLM
            self.urlSession.dataTask(with: request) { data, response, error in
                let elapsed = Date().timeIntervalSince(startTime)
                
                if let error = error {
                    let nsError = error as NSError
                    onLog("❌ Hálózati hiba: \(error.localizedDescription)", true)
                    onLog("🔍 Error domain: \(nsError.domain)", true)
                    onLog("🔍 Error code: \(nsError.code)", true)
                    onLog("⏱️ Eltelt idő: \(String(format: "%.1f", elapsed)) másodperc", true)
                    
                    if nsError.code == NSURLErrorTimedOut {
                        onLog("💡 Timeout hiba - lehetséges okok:", true)
                        onLog("  - Tűzfal blokkolja a kapcsolatot", true)
                        onLog("  - VPN szükséges", true)
                        onLog("  - Exchange szerver nem elérhető", true)
                        onLog("  - Szerver címe helytelen", true)
                    } else if nsError.code == NSURLErrorCannotConnectToHost {
                        onLog("💡 Nem lehet kapcsolódni - ellenőrizd:", true)
                        onLog("  - Szerver cím helyes-e", true)
                        onLog("  - Van-e internet kapcsolat", true)
                        onLog("  - Szükséges-e VPN", true)
                    }
                    
                    promise(.failure(ExchangeError.connectionFailed))
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    onLog("❌ Érvénytelen HTTP válasz", true)
                    promise(.failure(ExchangeError.requestFailed("Invalid response")))
                    return
                }
                
                onLog("📥 HTTP Válasz: \(httpResponse.statusCode) \(HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode))", httpResponse.statusCode != 200)
                
                // Log response headers
                if let headers = httpResponse.allHeaderFields as? [String: String] {
                    onLog("📋 Response headers:", false)
                    for (key, value) in headers.sorted(by: { $0.key < $1.key }) {
                        onLog("  \(key): \(value)", false)
                    }
                }
                
                // Log response body for debugging
                if let data = data, let responseBody = String(data: data, encoding: .utf8) {
                    onLog("📄 Response body (\(data.count) bytes):", false)
                    let preview = responseBody.prefix(500)
                    onLog(String(preview), false)
                    if responseBody.count > 500 {
                        onLog("... (truncated, total: \(responseBody.count) chars)", false)
                    }
                }
                
                if httpResponse.statusCode == 401 {
                    onLog("❌ HTTP 401: Authentikáció sikertelen", true)
                    onLog("", false)
                    onLog("⚠️ NTLM HANDSHAKE NEM SIKERÜLT", true)
                    onLog("", false)
                    onLog("💡 Lehetséges megoldások:", false)
                    onLog("   1. Kérj IT-tól hogy engedélyezze a Basic Auth-ot az EWS-en", false)
                    onLog("   2. Használj Microsoft Graph API-t OAuth2-vel (modern)", false)
                    onLog("   3. Próbálj VPN-t (ha elérhető)", false)
                    onLog("", false)
                    promise(.failure(ExchangeError.authenticationFailed))
                } else if httpResponse.statusCode == 200 {
                    onLog("✅ HTTP 200: Sikeres authentikáció és kapcsolat", false)
                    promise(.success(true))
                } else if httpResponse.statusCode == 404 {
                    onLog("❌ HTTP 404: EWS endpoint nem található", true)
                    onLog("💡 Lehet, hogy a szerver címe hibás vagy nem Exchange szerver", true)
                    promise(.failure(ExchangeError.requestFailed("EWS endpoint not found")))
                } else if httpResponse.statusCode >= 500 {
                    onLog("❌ HTTP \(httpResponse.statusCode): Szerver hiba", true)
                    promise(.failure(ExchangeError.requestFailed("Server error \(httpResponse.statusCode)")))
                } else {
                    onLog("❌ HTTP \(httpResponse.statusCode): Váratlan státusz", true)
                    promise(.failure(ExchangeError.requestFailed("HTTP \(httpResponse.statusCode)")))
                }
            }.resume()
        }.eraseToAnyPublisher()
    }

    // MARK: - Fetch Emails
    
    func fetchEmails(folder: EmailFolder = .inbox, password: String) -> AnyPublisher<[EmailMessage], Error> {
        Future { [weak self] promise in
            guard let self = self, let url = self.ewsUrl else {
                promise(.failure(ExchangeError.invalidConfiguration))
                return
            }
            
            let folderId = self.mapFolderToEWS(folder)
            let soapRequest = self.createFindItemsRequest(folderId: folderId)
            
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("text/xml; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.httpBody = soapRequest.data(using: .utf8)
            
            // Credentials stored in delegate
            self.currentCredentials = (self.config.fullUsername, password)
            
            self.urlSession.dataTask(with: request) { data, response, error in
                if let error = error {
                    promise(.failure(ExchangeError.connectionFailed))
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    promise(.failure(ExchangeError.requestFailed("Invalid response")))
                    return
                }
                
                if httpResponse.statusCode == 401 {
                    promise(.failure(ExchangeError.authenticationFailed))
                    return
                }
                
                guard let data = data else {
                    promise(.failure(ExchangeError.requestFailed("No data received")))
                    return
                }
                
                // Parse XML response
                do {
                    let emails = try self.parseEmailsFromXML(data)
                    promise(.success(emails))
                } catch {
                    promise(.failure(error))
                }
            }.resume()
        }.eraseToAnyPublisher()
    }
    
    // MARK: - Send Email
    
    func sendEmail(_ email: EmailMessage, password: String) -> AnyPublisher<Bool, Error> {
        Future { [weak self] promise in
            guard let self = self, let url = self.ewsUrl else {
                promise(.failure(ExchangeError.invalidConfiguration))
                return
            }
            
            let soapRequest = self.createSendEmailRequest(email: email)
            
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("text/xml; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.httpBody = soapRequest.data(using: .utf8)
            
            // Credentials stored in delegate
            self.currentCredentials = (self.config.fullUsername, password)
            
            self.urlSession.dataTask(with: request) { data, response, error in
                if let error = error {
                    promise(.failure(ExchangeError.connectionFailed))
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    promise(.failure(ExchangeError.requestFailed("Invalid response")))
                    return
                }
                
                if httpResponse.statusCode == 200 {
                    promise(.success(true))
                } else {
                    promise(.failure(ExchangeError.requestFailed("HTTP \(httpResponse.statusCode)")))
                }
            }.resume()
        }.eraseToAnyPublisher()
    }
    
    // MARK: - SOAP Request Builders
    
    private func createGetFolderRequest(folderId: String) -> String {
        return """
        <?xml version="1.0" encoding="utf-8"?>
        <soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/"
                       xmlns:t="http://schemas.microsoft.com/exchange/services/2006/types">
          <soap:Body>
            <GetFolder xmlns="http://schemas.microsoft.com/exchange/services/2006/messages">
              <FolderShape>
                <t:BaseShape>Default</t:BaseShape>
              </FolderShape>
              <FolderIds>
                <t:DistinguishedFolderId Id="\(folderId)"/>
              </FolderIds>
            </GetFolder>
          </soap:Body>
        </soap:Envelope>
        """
    }
    
    private func createFindItemsRequest(folderId: String, maxItems: Int = 50) -> String {
        return """
        <?xml version="1.0" encoding="utf-8"?>
        <soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/"
                       xmlns:t="http://schemas.microsoft.com/exchange/services/2006/types">
          <soap:Body>
            <FindItem xmlns="http://schemas.microsoft.com/exchange/services/2006/messages"
                      Traversal="Shallow">
              <ItemShape>
                <t:BaseShape>IdOnly</t:BaseShape>
                <t:AdditionalProperties>
                  <t:FieldURI FieldURI="item:Subject"/>
                  <t:FieldURI FieldURI="item:DateTimeReceived"/>
                  <t:FieldURI FieldURI="message:From"/>
                  <t:FieldURI FieldURI="message:IsRead"/>
                  <t:FieldURI FieldURI="item:HasAttachments"/>
                  <t:FieldURI FieldURI="message:InternetMessageId"/>
                </t:AdditionalProperties>
              </ItemShape>
              <IndexedPageItemView MaxEntriesReturned="\(maxItems)" Offset="0" BasePoint="Beginning"/>
              <ParentFolderIds>
                <t:DistinguishedFolderId Id="\(folderId)"/>
              </ParentFolderIds>
            </FindItem>
          </soap:Body>
        </soap:Envelope>
        """
    }
    
    private func createGetItemRequest(itemIds: [String]) -> String {
        let itemIdElements = itemIds.map { itemId in
            "<t:ItemId Id=\"\(itemId)\"/>"
        }.joined(separator: "\n")
        
        return """
        <?xml version="1.0" encoding="utf-8"?>
        <soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/"
                       xmlns:t="http://schemas.microsoft.com/exchange/services/2006/types">
          <soap:Body>
            <GetItem xmlns="http://schemas.microsoft.com/exchange/services/2006/messages">
              <ItemShape>
                <t:BaseShape>Default</t:BaseShape>
                <t:IncludeMimeContent>false</t:IncludeMimeContent>
                <t:BodyType>HTML</t:BodyType>
                <t:AdditionalProperties>
                  <t:FieldURI FieldURI="item:Body"/>
                  <t:FieldURI FieldURI="item:Subject"/>
                  <t:FieldURI FieldURI="item:DateTimeReceived"/>
                  <t:FieldURI FieldURI="message:From"/>
                  <t:FieldURI FieldURI="message:IsRead"/>
                  <t:FieldURI FieldURI="message:InternetMessageId"/>
                </t:AdditionalProperties>
              </ItemShape>
              <ItemIds>
                \(itemIdElements)
              </ItemIds>
            </GetItem>
          </soap:Body>
        </soap:Envelope>
        """
    }
    
    private func createSendEmailRequest(email: EmailMessage) -> String {
        let toAddresses = email.recipients.map { recipient in
            """
            <t:Mailbox>
              <t:EmailAddress>\(recipient.address)</t:EmailAddress>
            </t:Mailbox>
            """
        }.joined()
        
        return """
        <?xml version="1.0" encoding="utf-8"?>
        <soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/"
                       xmlns:t="http://schemas.microsoft.com/exchange/services/2006/types">
          <soap:Body>
            <CreateItem xmlns="http://schemas.microsoft.com/exchange/services/2006/messages"
                        MessageDisposition="SendAndSaveCopy">
              <SavedItemFolderId>
                <t:DistinguishedFolderId Id="sentitems"/>
              </SavedItemFolderId>
              <Items>
                <t:Message>
                  <t:Subject>\(email.subject.xmlEscaped)</t:Subject>
                  <t:Body BodyType="HTML">\(email.body.xmlEscaped)</t:Body>
                  <t:ToRecipients>
                    \(toAddresses)
                  </t:ToRecipients>
                </t:Message>
              </Items>
            </CreateItem>
          </soap:Body>
        </soap:Envelope>
        """
    }
    
    // MARK: - XML Parsing
    
    private func parseEmailsFromXML(_ data: Data) throws -> [EmailMessage] {
        var emails: [EmailMessage] = []
        
        let parser = XMLParser(data: data)
        let delegate = EWSXMLParserDelegate()
        parser.delegate = delegate
        
        guard parser.parse() else {
            throw ExchangeError.requestFailed("XML parsing failed")
        }
        
        // Convert parsed items to EmailMessage objects
        for item in delegate.items {
            let cleanBody = item.body.trimmingCharacters(in: .whitespacesAndNewlines)
            
            // Use InternetMessageId or ItemId as unique messageId
            let messageId = !item.internetMessageId.isEmpty ? item.internetMessageId : item.itemId
            
            // Ha HTML bodyType, akkor az htmlBody-ba rakjuk, és plain text verziót készítünk
            var plainText: String
            var htmlContent: String?
            
            if item.bodyType == "HTML" && !cleanBody.isEmpty {
                htmlContent = cleanBody
                // HTML-ből kivonunk egy egyszerű szöveget
                plainText = stripHTMLTags(from: cleanBody)
            } else {
                plainText = cleanBody
                htmlContent = nil
            }
            
            // Ha nincs tartalom, használjuk a tárgyat
            if plainText.isEmpty {
                plainText = item.subject
            }
            
            let email = EmailMessage(
                id: UUID(),
                accountId: account.id,
                messageId: messageId,
                subject: item.subject,
                sender: EmailAddress(name: item.fromName.isEmpty ? item.fromEmail : item.fromName, address: item.fromEmail),
                recipients: [],
                body: plainText,
                htmlBody: htmlContent,
                date: item.dateReceived,
                isRead: item.isRead,
                priority: .none,
                folder: .inbox
            )
            emails.append(email)
        }
        
        return emails
    }
    
    // MARK: - Helper method to strip HTML tags
    private func stripHTMLTags(from html: String) -> String {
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
    
    // MARK: - Helper Methods
    
    private func mapFolderToEWS(_ folder: EmailFolder) -> String {
        switch folder {
        case .inbox: return "inbox"
        case .sent: return "sentitems"
        case .drafts: return "drafts"
        case .trash: return "deleteditems"
        case .archive: return "archive"
        case .spam: return "junkemail"
        case .custom: return "inbox"
        }
    }
}

// MARK: - Exchange Configuration

struct ExchangeConfig {
    let serverUrl: String
    let domain: String
    let username: String
    let email: String
    
    var fullUsername: String {
        if domain.isEmpty {
            return username
        }
        return "\(domain)\\\(username)"
    }
}

// MARK: - Exchange Error

enum ExchangeError: LocalizedError {
    case invalidConfiguration
    case authenticationFailed
    case connectionFailed
    case requestFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidConfiguration:
            return "Érvénytelen Exchange konfiguráció"
        case .authenticationFailed:
            return "Hitelesítés sikertelen"
        case .connectionFailed:
            return "Kapcsolódás sikertelen az Exchange szerverhez"
        case .requestFailed(let message):
            return "Kérés sikertelen: \(message)"
        }
    }
}

// MARK: - EWS XML Parser Delegate

class EWSXMLParserDelegate: NSObject, XMLParserDelegate {
    var items: [EWSItem] = []
    private var currentItem: EWSItem?
    private var currentElement = ""
    private var currentValue = ""
    private var isInBody = false
    private var bodyType: String?
    private var currentItemId: String = ""
    
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        currentElement = elementName
        currentValue = ""
        
        if elementName == "Message" || elementName == "t:Message" {
            currentItem = EWSItem()
            currentItemId = ""
        }
        
        if elementName == "ItemId" || elementName == "t:ItemId" {
            // Extract ItemId from attributes
            currentItemId = attributeDict["Id"] ?? attributeDict["t:Id"] ?? ""
        }
        
        if elementName == "Body" || elementName == "t:Body" {
            isInBody = true
            bodyType = attributeDict["BodyType"] ?? attributeDict["t:BodyType"]
            currentValue = ""
        }
    }
    
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        // Always append characters, as they may come in multiple chunks
        currentValue += string
    }
    
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        guard var item = currentItem else { return }
        
        let trimmedValue = currentValue.trimmingCharacters(in: .whitespacesAndNewlines)
        
        switch elementName {
        case "ItemId", "t:ItemId":
            item.itemId = currentItemId
        case "InternetMessageId", "t:InternetMessageId":
            item.internetMessageId = trimmedValue
        case "Subject", "t:Subject":
            item.subject = trimmedValue
        case "Body", "t:Body":
            isInBody = false
            item.body = currentValue  // Keep full content including whitespace for HTML
            item.bodyType = bodyType ?? "Text"
            
            // Debug log
            print("📧 [XML Parser] Body element ended:")
            print("   - BodyType: \(item.bodyType)")
            print("   - Length: \(currentValue.count) characters")
            print("   - Preview: \(String(currentValue.prefix(200)))")
            
        case "From", "t:From":
            // From parsing would need sub-elements
            break
        case "DateTimeReceived", "t:DateTimeReceived":
            item.dateReceived = ISO8601DateFormatter().date(from: trimmedValue) ?? Date()
        case "IsRead", "t:IsRead":
            item.isRead = trimmedValue.lowercased() == "true"
        case "HasAttachments", "t:HasAttachments":
            item.hasAttachments = trimmedValue.lowercased() == "true"
        case "Message", "t:Message":
            if let item = currentItem {
                print("📧 [XML Parser] Message complete:")
                print("   - ItemId: '\(item.itemId)'")
                print("   - InternetMessageId: '\(item.internetMessageId)'")
                print("   - Subject: '\(item.subject)'")
                print("   - Body length: \(item.body.count)")
                items.append(item)
            }
            currentItem = nil
            currentItemId = ""
        default:
            break
        }
        
        currentItem = item
        currentValue = ""
    }
}

// MARK: - EWS Item Model

struct EWSItem {
    var itemId: String = ""  // EWS ItemId for unique identification
    var internetMessageId: String = ""  // RFC822 Message-ID
    var subject: String = ""
    var body: String = ""
    var bodyType: String = "Text"
    var fromName: String = ""
    var fromEmail: String = ""
    var dateReceived: Date = Date()
    var isRead: Bool = false
    var hasAttachments: Bool = false
}

// MARK: - ItemId Parser Delegate (for FindItem responses)

class ItemIdParserDelegate: NSObject, XMLParserDelegate {
    var itemIds: [String] = []
    private var currentItemId: String = ""
    
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        if elementName == "ItemId" || elementName == "t:ItemId" {
            if let itemId = attributeDict["Id"] ?? attributeDict["t:Id"] {
                itemIds.append(itemId)
            }
        }
    }
}

// MARK: - String XML Extension

extension String {
    var xmlEscaped: String {
        return self
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "'", with: "&apos;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
