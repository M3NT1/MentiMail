import Foundation
import Combine

// MARK: - CURL-based Exchange Service with native NTLM support
// Uses macOS built-in curl with --ntlm flag for Exchange authentication

class CurlExchangeService {
    private let account: EmailAccount
    private let config: ExchangeConfig
    private let cookieJar: String // Persistent cookie file for NTLM session
    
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
            username: account.exchangeUsername ?? account.emailAddress.components(separatedBy: "@").first ?? "",
            email: account.emailAddress
        )
        // Create persistent cookie jar for this account's NTLM session
        self.cookieJar = NSTemporaryDirectory() + "ews_cookies_\(account.id.uuidString).txt"
    }
    
    // MARK: - Authentication
    
    func authenticate(username: String, password: String, onLog: @escaping (String, Bool) -> Void) -> AnyPublisher<Bool, Error> {
        Future { [weak self] promise in
            guard let self = self, let url = self.ewsUrl else {
                onLog("❌ EWS URL konfigurálása sikertelen", true)
                promise(.failure(ExchangeError.invalidConfiguration))
                return
            }
            
            onLog("🔗 EWS URL: \(url.absoluteString)", false)
            onLog("👤 Felhasználónév: \(username)", false)
            onLog("🔐 Jelszó hossza: \(password.count) karakter", false)
            onLog("🔧 CURL NTLM authentikáció (natív macOS támogatás)", false)
            
            let soapRequest = self.createGetFolderRequest(folderId: "inbox")
            
            // Create temporary file for SOAP request
            let tempRequestFile = NSTemporaryDirectory() + "ews_request_\(UUID().uuidString).xml"
            let tempResponseFile = NSTemporaryDirectory() + "ews_response_\(UUID().uuidString).xml"
            
            do {
                try soapRequest.write(toFile: tempRequestFile, atomically: true, encoding: .utf8)
            } catch {
                onLog("❌ Temp fájl írása sikertelen: \(error.localizedDescription)", true)
                promise(.failure(error))
                return
            }
            
            // Build curl command with NTLM auth and persistent cookies
            let curlCommand = """
            /usr/bin/curl -X POST '\(url.absoluteString)' \
              --ntlm \
              -u '\(username):\(password)' \
              -H 'Content-Type: text/xml; charset=utf-8' \
              -d @'\(tempRequestFile)' \
              -o '\(tempResponseFile)' \
              -w '%{http_code}' \
              -s \
              --max-time 30 \
              -k \
              -c '\(self.cookieJar)' \
              -b '\(self.cookieJar)'
            """
            
            onLog("📤 CURL NTLM request indítása (cookie session)...", false)
            onLog("🔍 Cookie jar: \(self.cookieJar)", false)
            
            let startTime = Date()
            
            // Execute curl via Process
            self.executeCurl(command: curlCommand) { result in
                let elapsed = Date().timeIntervalSince(startTime)
                
                switch result {
                case .success(let statusCode):
                    onLog("📥 HTTP Status: \(statusCode)", statusCode != "200")
                    onLog("⏱️ Eltelt idő: \(String(format: "%.1f", elapsed)) másodperc", false)
                    
                    if statusCode == "200" {
                        onLog("✅ CURL NTLM authentikáció SIKERES!", false)
                        
                        // Read response
                        if let responseData = try? String(contentsOfFile: tempResponseFile, encoding: .utf8) {
                            onLog("📄 Response méret: \(responseData.count) karakter", false)
                            let preview = responseData.prefix(200)
                            onLog("📄 Response preview: \(preview)...", false)
                        }
                        
                        // Cleanup temp files
                        try? FileManager.default.removeItem(atPath: tempRequestFile)
                        try? FileManager.default.removeItem(atPath: tempResponseFile)
                        
                        promise(.success(true))
                    } else if statusCode == "401" {
                        onLog("❌ HTTP 401: CURL NTLM authentikáció sikertelen", true)
                        onLog("", false)
                        onLog("⚠️ Ellenőrizd:", true)
                        onLog("  - Username: \(username)", false)
                        onLog("  - Jelszó helyes?", false)
                        onLog("  - Domain: \(self.config.domain)", false)
                        
                        try? FileManager.default.removeItem(atPath: tempRequestFile)
                        try? FileManager.default.removeItem(atPath: tempResponseFile)
                        
                        promise(.failure(ExchangeError.authenticationFailed))
                    } else {
                        onLog("❌ HTTP \(statusCode): Váratlan státusz", true)
                        
                        try? FileManager.default.removeItem(atPath: tempRequestFile)
                        try? FileManager.default.removeItem(atPath: tempResponseFile)
                        
                        promise(.failure(ExchangeError.requestFailed("HTTP \(statusCode)")))
                    }
                    
                case .failure(let error):
                    onLog("❌ CURL hiba: \(error.localizedDescription)", true)
                    onLog("⏱️ Eltelt idő: \(String(format: "%.1f", elapsed)) másodperc", true)
                    
                    try? FileManager.default.removeItem(atPath: tempRequestFile)
                    try? FileManager.default.removeItem(atPath: tempResponseFile)
                    
                    promise(.failure(error))
                }
            }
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
            let username = self.config.fullUsername
            
            print("📧 [CurlExchangeService] STEP 1: FindItem - Getting email list...")
            
            // STEP 1: FindItem to get ItemIds
            let findItemRequest = self.createFindItemsRequest(folderId: folderId)
            
            self.executeSoapRequest(url: url, username: username, password: password, soapRequest: findItemRequest) { result in
                switch result {
                case .success(let data):
                    do {
                        // Parse ItemIds from FindItem response
                        let itemIds = try self.parseItemIdsFromXML(data)
                        print("📧 [CurlExchangeService] Found \(itemIds.count) items")
                        
                        if itemIds.isEmpty {
                            promise(.success([]))
                            return
                        }
                        
                        print("📧 [CurlExchangeService] STEP 2: GetItem - Fetching full content for \(itemIds.count) emails...")
                        
                        // STEP 2: GetItem to fetch full content
                        let getItemRequest = self.createGetItemRequest(itemIds: itemIds)
                        
                        self.executeSoapRequest(url: url, username: username, password: password, soapRequest: getItemRequest) { getResult in
                            switch getResult {
                            case .success(let emailData):
                                do {
                                    let emails = try self.parseEmailsFromXML(emailData)
                                    print("📧 [CurlExchangeService] Successfully parsed \(emails.count) emails with full content")
                                    promise(.success(emails))
                                } catch {
                                    print("📧 [CurlExchangeService] GetItem parse error: \(error)")
                                    promise(.failure(error))
                                }
                            case .failure(let error):
                                promise(.failure(error))
                            }
                        }
                    } catch {
                        print("📧 [CurlExchangeService] FindItem parse error: \(error)")
                        promise(.failure(error))
                    }
                case .failure(let error):
                    promise(.failure(error))
                }
            }
        }.eraseToAnyPublisher()
    }
    
    // MARK: - Helper method for SOAP requests
    
    private func executeSoapRequest(url: URL, username: String, password: String, soapRequest: String, completion: @escaping (Result<Data, Error>) -> Void) {
        let tempRequestFile = NSTemporaryDirectory() + "ews_req_\(UUID().uuidString).xml"
        let tempResponseFile = NSTemporaryDirectory() + "ews_resp_\(UUID().uuidString).xml"
        
        do {
            try soapRequest.write(toFile: tempRequestFile, atomically: true, encoding: .utf8)
        } catch {
            completion(.failure(error))
            return
        }
        
        let curlCommand = """
        /usr/bin/curl -X POST '\(url.absoluteString)' \
          --ntlm \
          -u '\(username):\(password)' \
          -H 'Content-Type: text/xml; charset=utf-8' \
          -d @'\(tempRequestFile)' \
          -o '\(tempResponseFile)' \
          -w '%{http_code}' \
          -s \
          --max-time 30 \
          -k \
          -c '\(self.cookieJar)' \
          -b '\(self.cookieJar)'
        """
        
        executeCurl(command: curlCommand) { result in
            switch result {
            case .success(let statusCode):
                if statusCode == "200" {
                    if let responseData = try? Data(contentsOf: URL(fileURLWithPath: tempResponseFile)) {
                        completion(.success(responseData))
                    } else {
                        completion(.failure(ExchangeError.requestFailed("No response data")))
                    }
                } else {
                    if let responseData = try? Data(contentsOf: URL(fileURLWithPath: tempResponseFile)),
                       let responseStr = String(data: responseData, encoding: .utf8) {
                        print("📧 [SOAP Error Response]: \(responseStr.prefix(500))")
                    }
                    completion(.failure(ExchangeError.requestFailed("HTTP \(statusCode)")))
                }
            case .failure(let error):
                completion(.failure(error))
            }
            
            // Cleanup temp files
            try? FileManager.default.removeItem(atPath: tempRequestFile)
            try? FileManager.default.removeItem(atPath: tempResponseFile)
        }
    }
    
    // MARK: - Send Email
    
    func sendEmail(_ email: EmailMessage, password: String) -> AnyPublisher<Bool, Error> {
        Future { [weak self] promise in
            guard let self = self, let url = self.ewsUrl else {
                promise(.failure(ExchangeError.invalidConfiguration))
                return
            }
            
            let soapRequest = self.createSendEmailRequest(email: email)
            let username = self.config.fullUsername
            
            let tempRequestFile = NSTemporaryDirectory() + "ews_send_\(UUID().uuidString).xml"
            let tempResponseFile = NSTemporaryDirectory() + "ews_send_resp_\(UUID().uuidString).xml"
            
            do {
                try soapRequest.write(toFile: tempRequestFile, atomically: true, encoding: .utf8)
            } catch {
                promise(.failure(error))
                return
            }
            
            let curlCommand = """
            /usr/bin/curl -X POST '\(url.absoluteString)' \
              --ntlm \
              -u '\(username):\(password)' \
              -H 'Content-Type: text/xml; charset=utf-8' \
              -d @'\(tempRequestFile)' \
              -o '\(tempResponseFile)' \
              -w '%{http_code}' \
              -s \
              --max-time 30 \
              -k \
              -c '\(self.cookieJar)' \
              -b '\(self.cookieJar)'
            """
            
            self.executeCurl(command: curlCommand) { result in
                defer {
                    try? FileManager.default.removeItem(atPath: tempRequestFile)
                    try? FileManager.default.removeItem(atPath: tempResponseFile)
                }
                
                switch result {
                case .success(let statusCode):
                    promise(statusCode == "200" ? .success(true) : .failure(ExchangeError.requestFailed("HTTP \(statusCode)")))
                case .failure(let error):
                    promise(.failure(error))
                }
            }
        }.eraseToAnyPublisher()
    }
    
    // MARK: - CURL Execution Helper
    
    private func executeCurl(command: String, completion: @escaping (Result<String, Error>) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/sh")
            process.arguments = ["-c", command]
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            do {
                try process.run()
                process.waitUntilExit()
                
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                
                if process.terminationStatus == 0 {
                    completion(.success(output))
                } else {
                    completion(.failure(NSError(domain: "CurlError", code: Int(process.terminationStatus), userInfo: [NSLocalizedDescriptionKey: "CURL failed with exit code \(process.terminationStatus)"])))
                }
            } catch {
                completion(.failure(error))
            }
        }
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
    
    private func parseItemIdsFromXML(_ data: Data) throws -> [String] {
        let parser = XMLParser(data: data)
        let delegate = ItemIdParserDelegate()
        parser.delegate = delegate
        
        guard parser.parse() else {
            throw ExchangeError.requestFailed("ItemId XML parsing failed")
        }
        
        return delegate.itemIds
    }
    
    private func parseEmailsFromXML(_ data: Data) throws -> [EmailMessage] {
        var emails: [EmailMessage] = []
        
        let parser = XMLParser(data: data)
        let delegate = EWSXMLParserDelegate()
        parser.delegate = delegate
        
        guard parser.parse() else {
            throw ExchangeError.requestFailed("XML parsing failed")
        }
        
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
