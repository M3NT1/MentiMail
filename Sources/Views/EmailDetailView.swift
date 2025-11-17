import SwiftUI
import WebKit

import SwiftUI

struct EmailDetailView: View {
    let email: EmailMessage
    @EnvironmentObject var emailManager: EmailManager
    @State private var showingReply = false
    @State private var showingForward = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Fixed Header Section (Non-scrollable)
            VStack(alignment: .leading, spacing: 16) {
                // Header
                EmailHeader(email: email)
                
                Divider()
                
                // Priority & Actions Bar
                HStack {
                    // Priority Selector
                    Menu {
                        ForEach(EmailPriority.allCases, id: \.self) { priority in
                            Button(action: {
                                emailManager.setPriority(priority, for: email)
                            }) {
                                HStack {
                                    Image(systemName: priority.icon)
                                    Text(priority.rawValue)
                                    if email.priority == priority {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack {
                            Image(systemName: email.priority.icon)
                            Text(email.priority.rawValue)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color(email.priority.color).opacity(0.2))
                        .foregroundColor(Color(email.priority.color))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    
                    Spacer()
                    
                    // Action Buttons
                    HStack(spacing: 12) {
                        Button(action: { showingReply = true }) {
                            Label("Válasz", systemImage: "arrowshape.turn.up.left")
                        }
                        
                        Button(action: { showingForward = true }) {
                            Label("Továbbítás", systemImage: "arrowshape.turn.up.forward")
                        }
                        
                        Menu {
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
                            Button("Jövő hét hétfő") {
                                let nextWeek = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: Date())!
                                let monday = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: nextWeek)!
                                emailManager.snoozeEmail(email, until: monday)
                            }
                        } label: {
                            Label("Snooze", systemImage: "clock")
                        }
                        
                        Button(action: { emailManager.archiveEmail(email) }) {
                            Label("Archiválás", systemImage: "archivebox")
                        }
                        
                        Button(role: .destructive, action: { emailManager.deleteEmail(email) }) {
                            Label("Törlés", systemImage: "trash")
                        }
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)
                
                // Attachments
                if !email.attachments.isEmpty {
                    AttachmentsView(attachments: email.attachments)
                }
            }
            .padding()
            .background(Color(NSColor.windowBackgroundColor))
            
            Divider()
            
            // Scrollable Content Section (Only email body)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if let htmlBody = email.htmlBody {
                        DynamicHTMLEmailView(htmlContent: htmlBody)
                    } else {
                        Text(email.body)
                            .textSelection(.enabled)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
            }
        }
        .onAppear {
            if !email.isRead {
                emailManager.markAsRead(email)
            }
        }
        .sheet(isPresented: $showingReply) {
            ComposeEmailView(replyTo: email)
        }
        .sheet(isPresented: $showingForward) {
            ComposeEmailView(forward: email)
        }
    }
}

// MARK: - Email Header

struct EmailHeader: View {
    let email: EmailMessage
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Subject
            Text(email.subject)
                .font(.title2)
                .fontWeight(.bold)
            
            // Sender Info - Always Visible
            HStack(spacing: 8) {
                Circle()
                    .fill(Color.accentColor.opacity(0.3))
                    .frame(width: 40, height: 40)
                    .overlay {
                        Text(String(email.sender.displayName.prefix(1).uppercased()))
                            .font(.headline)
                            .foregroundColor(.accentColor)
                    }
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(email.sender.displayName)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        Spacer()
                        
                        Text(email.date, style: .date)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text(email.date, style: .time)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text(email.sender.address)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Button(action: { 
                            withAnimation(.easeInOut(duration: 0.2)) {
                                isExpanded.toggle()
                            }
                        }) {
                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            
            // Recipients Details - Expandable
            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Divider()
                    
                    // From (detailed)
                    RecipientRow(
                        label: "Feladó:",
                        recipients: [email.sender]
                    )
                    
                    // To
                    if !email.recipients.isEmpty {
                        RecipientRow(
                            label: "Címzett:",
                            recipients: email.recipients
                        )
                    }
                    
                    // CC
                    if !email.ccRecipients.isEmpty {
                        RecipientRow(
                            label: "Másolat:",
                            recipients: email.ccRecipients
                        )
                    }
                }
                .padding(.leading, 48)
                .transition(.opacity)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
        .cornerRadius(8)
    }
}

// MARK: - Recipient Row

struct RecipientRow: View {
    let label: String
    let recipients: [EmailAddress]
    
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
                .frame(width: 70, alignment: .leading)
            
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(recipients.enumerated()), id: \.offset) { _, recipient in
                    HStack(spacing: 4) {
                        Text(recipient.displayName)
                            .font(.caption)
                        
                        Text("<\(recipient.address)>")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
        }
    }
}

// MARK: - Attachments View

struct AttachmentsView: View {
    let attachments: [EmailAttachment]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Mellékletek (\(attachments.count))")
                .font(.headline)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(attachments) { attachment in
                        AttachmentCard(attachment: attachment)
                    }
                }
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
}

struct AttachmentCard: View {
    let attachment: EmailAttachment
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: iconForMimeType(attachment.mimeType))
                .font(.system(size: 32))
                .foregroundColor(.accentColor)
            
            Text(attachment.filename)
                .font(.caption)
                .lineLimit(1)
                .frame(width: 100)
            
            Text(attachment.formattedSize)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
    }
    
    private func iconForMimeType(_ mimeType: String) -> String {
        if mimeType.hasPrefix("image/") {
            return "photo"
        } else if mimeType.hasPrefix("video/") {
            return "video"
        } else if mimeType.contains("pdf") {
            return "doc.text"
        } else if mimeType.contains("zip") || mimeType.contains("compressed") {
            return "doc.zipper"
        } else {
            return "doc"
        }
    }
}

// MARK: - HTML Email View

struct HTMLEmailView: NSViewRepresentable {
    let htmlContent: String
    
    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        
        // Allow dynamic height
        webView.navigationDelegate = context.coordinator
        
        // Enhanced HTML with proper styling
        let styledHTML = """
        <!DOCTYPE html>
        <html>
        <head>
            <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
            <style>
                * {
                    box-sizing: border-box;
                }
                body {
                    margin: 0;
                    padding: 16px;
                    font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Helvetica, Arial, sans-serif;
                    font-size: 14px;
                    line-height: 1.6;
                    color: #333;
                    word-wrap: break-word;
                    overflow-wrap: break-word;
                }
                img {
                    max-width: 100%;
                    height: auto;
                }
                table {
                    border-collapse: collapse;
                    width: 100%;
                    max-width: 100%;
                }
                pre {
                    white-space: pre-wrap;
                    word-wrap: break-word;
                    background: #f5f5f5;
                    padding: 12px;
                    border-radius: 4px;
                    overflow-x: auto;
                }
                a {
                    color: #007AFF;
                    text-decoration: none;
                }
                a:hover {
                    text-decoration: underline;
                }
                blockquote {
                    border-left: 3px solid #ddd;
                    margin-left: 0;
                    padding-left: 16px;
                    color: #666;
                }
            </style>
        </head>
        <body>
        \(htmlContent)
        </body>
        </html>
        """
        
        webView.loadHTMLString(styledHTML, baseURL: nil)
        return webView
    }
    
    func updateNSView(_ nsView: WKWebView, context: Context) {
        // Only reload if content changed
        let styledHTML = """
        <!DOCTYPE html>
        <html>
        <head>
            <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
            <style>
                * {
                    box-sizing: border-box;
                }
                body {
                    margin: 0;
                    padding: 16px;
                    font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Helvetica, Arial, sans-serif;
                    font-size: 14px;
                    line-height: 1.6;
                    color: #333;
                    word-wrap: break-word;
                    overflow-wrap: break-word;
                }
                img {
                    max-width: 100%;
                    height: auto;
                }
                table {
                    border-collapse: collapse;
                    width: 100%;
                    max-width: 100%;
                }
                pre {
                    white-space: pre-wrap;
                    word-wrap: break-word;
                    background: #f5f5f5;
                    padding: 12px;
                    border-radius: 4px;
                    overflow-x: auto;
                }
                a {
                    color: #007AFF;
                    text-decoration: none;
                }
                a:hover {
                    text-decoration: underline;
                }
                blockquote {
                    border-left: 3px solid #ddd;
                    margin-left: 0;
                    padding-left: 16px;
                    color: #666;
                }
            </style>
        </head>
        <body>
        \(htmlContent)
        </body>
        </html>
        """
        
        nsView.loadHTMLString(styledHTML, baseURL: nil)
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    class Coordinator: NSObject, WKNavigationDelegate {
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            // Open links in default browser
            if navigationAction.navigationType == .linkActivated,
               let url = navigationAction.request.url {
                NSWorkspace.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}

// MARK: - Dynamic HTML Email View (Auto-adjusting height)

struct DynamicHTMLEmailView: View {
    let htmlContent: String
    @State private var contentHeight: CGFloat = 400
    
    var body: some View {
        DynamicHTMLWebView(htmlContent: htmlContent, contentHeight: $contentHeight)
            .frame(height: max(contentHeight, 400))
    }
}

struct DynamicHTMLWebView: NSViewRepresentable {
    let htmlContent: String
    @Binding var contentHeight: CGFloat
    
    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.add(context.coordinator, name: "heightChanged")
        
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        
        // Enhanced HTML with height detection JavaScript
        let styledHTML = """
        <!DOCTYPE html>
        <html>
        <head>
            <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
            <style>
                * {
                    box-sizing: border-box;
                }
                html, body {
                    margin: 0;
                    padding: 0;
                    overflow-x: hidden;
                }
                body {
                    padding: 16px;
                    font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Helvetica, Arial, sans-serif;
                    font-size: 14px;
                    line-height: 1.6;
                    color: #333;
                    word-wrap: break-word;
                    overflow-wrap: break-word;
                }
                img {
                    max-width: 100%;
                    height: auto;
                }
                table {
                    border-collapse: collapse;
                    width: 100%;
                    max-width: 100%;
                    table-layout: auto;
                }
                td, th {
                    padding: 8px;
                    border: 1px solid #ddd;
                }
                pre {
                    white-space: pre-wrap;
                    word-wrap: break-word;
                    background: #f5f5f5;
                    padding: 12px;
                    border-radius: 4px;
                    overflow-x: auto;
                }
                code {
                    background: #f5f5f5;
                    padding: 2px 6px;
                    border-radius: 3px;
                    font-family: 'SF Mono', Monaco, 'Courier New', monospace;
                }
                a {
                    color: #007AFF;
                    text-decoration: none;
                }
                a:hover {
                    text-decoration: underline;
                }
                blockquote {
                    border-left: 3px solid #ddd;
                    margin-left: 0;
                    padding-left: 16px;
                    color: #666;
                }
            </style>
            <script>
                function updateHeight() {
                    const height = Math.max(
                        document.body.scrollHeight,
                        document.body.offsetHeight,
                        document.documentElement.clientHeight,
                        document.documentElement.scrollHeight,
                        document.documentElement.offsetHeight
                    );
                    window.webkit.messageHandlers.heightChanged.postMessage(height);
                }
                
                // Update height when content loads
                window.addEventListener('load', function() {
                    updateHeight();
                    // Re-check after images load
                    setTimeout(updateHeight, 100);
                    setTimeout(updateHeight, 500);
                    setTimeout(updateHeight, 1000);
                });
                
                // Update on window resize
                window.addEventListener('resize', updateHeight);
                
                // Observer for dynamic content changes
                const observer = new MutationObserver(updateHeight);
                observer.observe(document.body, {
                    childList: true,
                    subtree: true,
                    attributes: true
                });
            </script>
        </head>
        <body>
        \(htmlContent)
        </body>
        </html>
        """
        
        webView.loadHTMLString(styledHTML, baseURL: nil)
        return webView
    }
    
    func updateNSView(_ nsView: WKWebView, context: Context) {
        // Only reload if content changed significantly
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(contentHeight: $contentHeight)
    }
    
    class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        @Binding var contentHeight: CGFloat
        
        init(contentHeight: Binding<CGFloat>) {
            _contentHeight = contentHeight
        }
        
        // Handle height change messages from JavaScript
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "heightChanged",
               let height = message.body as? CGFloat {
                DispatchQueue.main.async {
                    self.contentHeight = height
                }
            } else if message.name == "heightChanged",
                      let height = message.body as? Double {
                DispatchQueue.main.async {
                    self.contentHeight = CGFloat(height)
                }
            } else if message.name == "heightChanged",
                      let height = message.body as? Int {
                DispatchQueue.main.async {
                    self.contentHeight = CGFloat(height)
                }
            }
        }
        
        // Open links in default browser
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if navigationAction.navigationType == .linkActivated,
               let url = navigationAction.request.url {
                NSWorkspace.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}

// MARK: - Compose Email View

struct ComposeEmailView: View {
    @Environment(\.dismiss) var dismiss
    
    var replyTo: EmailMessage?
    var forward: EmailMessage?
    
    @State private var to: String = ""
    @State private var cc: String = ""
    @State private var subject: String = ""
    @State private var emailBody: String = ""
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case to, cc, subject
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text(title)
                    .font(.headline)
                
                Spacer()
                
                Button("Mégse") {
                    dismiss()
                }
                .keyboardShortcut(.escape)
                
                Button("Küldés") {
                    sendEmail()
                }
                .keyboardShortcut(.return, modifiers: [.command])
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // Form
            VStack(spacing: 12) {
                TextField("Címzett:", text: $to)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField, equals: .to)
                TextField("Másolat:", text: $cc)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField, equals: .cc)
                TextField("Tárgy:", text: $subject)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField, equals: .subject)
                
                Divider()
                
                TextEditor(text: $emailBody)
                    .frame(minHeight: 300)
            }
            .padding()
        }
        .frame(width: 600, height: 500)
        .onAppear {
            setupReplyOrForward()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                focusedField = .to
            }
        }
    }
    
    private var title: String {
        if replyTo != nil {
            return "Válasz"
        } else if forward != nil {
            return "Továbbítás"
        }
        return "Új email"
    }
    
    private func setupReplyOrForward() {
        if let reply = replyTo {
            to = reply.sender.address
            subject = "RE: \(reply.subject)"
            emailBody = "\n\n---\n\(reply.body)"
        } else if let fwd = forward {
            subject = "FW: \(fwd.subject)"
            emailBody = "\n\n---\n\(fwd.body)"
        }
    }
    
    private func sendEmail() {
        // TODO: Implement send
        dismiss()
    }
}
