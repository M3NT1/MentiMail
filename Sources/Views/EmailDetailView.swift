import SwiftUI
import WebKit

import SwiftUI

struct EmailDetailView: View {
    let email: EmailMessage
    @EnvironmentObject var emailManager: EmailManager
    @State private var showingReply = false
    @State private var showingForward = false
    
    var body: some View {
        ScrollView {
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
                
                // Body
                if let htmlBody = email.htmlBody {
                    HTMLEmailView(htmlContent: htmlBody)
                        .frame(minHeight: 300)
                } else {
                    Text(email.body)
                        .textSelection(.enabled)
                        .padding()
                }
                
                Spacer()
            }
            .padding()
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
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Subject
            Text(email.subject)
                .font(.title2)
                .fontWeight(.bold)
            
            // From
            HStack(spacing: 8) {
                Circle()
                    .fill(Color.accentColor.opacity(0.3))
                    .frame(width: 40, height: 40)
                    .overlay {
                        Text(String(email.sender.displayName.prefix(1).uppercased()))
                            .font(.headline)
                            .foregroundColor(.accentColor)
                    }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(email.sender.displayName)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    Text(email.sender.address)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Text(email.date, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(email.date, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // To/CC
            if !email.recipients.isEmpty {
                HStack {
                    Text("Címzett:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(email.recipients.map { $0.displayName }.joined(separator: ", "))
                        .font(.caption)
                        .lineLimit(1)
                }
            }
            
            if !email.ccRecipients.isEmpty {
                HStack {
                    Text("Másolat:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(email.ccRecipients.map { $0.displayName }.joined(separator: ", "))
                        .font(.caption)
                        .lineLimit(1)
                }
            }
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
        let webView = WKWebView()
        webView.loadHTMLString(htmlContent, baseURL: nil)
        return webView
    }
    
    func updateNSView(_ nsView: WKWebView, context: Context) {
        nsView.loadHTMLString(htmlContent, baseURL: nil)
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
