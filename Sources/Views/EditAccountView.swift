import SwiftUI

struct EditAccountView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var emailManager: EmailManager
    
    let account: EmailAccount
    
    @State private var name: String
    @State private var email: String
    @State private var password: String = ""
    
    // Exchange specific
    @State private var exchangeServer: String
    @State private var exchangeDomain: String
    @State private var username: String
    
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var changePassword = false
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case name, email, server, domain, username, password
    }
    
    init(account: EmailAccount) {
        self.account = account
        _name = State(initialValue: account.name)
        _email = State(initialValue: account.emailAddress)
        _exchangeServer = State(initialValue: account.exchangeServer ?? "")
        _exchangeDomain = State(initialValue: account.exchangeDomain ?? "")
        _username = State(initialValue: account.exchangeUsername ?? "")
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Fiók szerkesztése")
                .font(.title)
                .fontWeight(.bold)
            
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Fiók neve:")
                    TextField("Írd be a fiók nevét...", text: $name)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .name)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Email cím:")
                    TextField("email@pelda.com", text: $email)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .email)
                        .disabled(true) // Email nem módosítható
                        .foregroundColor(.secondary)
                }
                
                if account.accountType == .exchange {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Exchange szerver:")
                        TextField("mail.ceg.hu", text: $exchangeServer)
                            .textFieldStyle(.roundedBorder)
                            .focused($focusedField, equals: .server)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Domain:")
                        TextField("CEG (opcionális)", text: $exchangeDomain)
                            .textFieldStyle(.roundedBorder)
                            .focused($focusedField, equals: .domain)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Felhasználónév:")
                        TextField("felhasznalo.nev", text: $username)
                            .textFieldStyle(.roundedBorder)
                            .focused($focusedField, equals: .username)
                    }
                }
                
                Divider()
                
                Toggle("Jelszó módosítása", isOn: $changePassword)
                
                if changePassword {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Új jelszó:")
                        SecureField("", text: $password)
                            .textFieldStyle(.roundedBorder)
                            .focused($focusedField, equals: .password)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack {
                Button("Mégse") {
                    dismiss()
                }
                .keyboardShortcut(.escape)
                
                Spacer()
                
                Button("Mentés") {
                    saveAccount()
                }
                .keyboardShortcut(.return)
                .buttonStyle(.borderedProminent)
                .disabled(!isFormValid)
            }
            .padding()
        }
        .frame(width: 500, height: account.accountType == .exchange ? 650 : 500)
        .onAppear {
            focusedField = .name
        }
        .alert("Hiba", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }
    
    private var isFormValid: Bool {
        if name.isEmpty || email.isEmpty {
            return false
        }
        
        if account.accountType == .exchange {
            if exchangeServer.isEmpty || username.isEmpty {
                return false
            }
        }
        
        if changePassword && password.isEmpty {
            return false
        }
        
        return true
    }
    
    private func saveAccount() {
        let updatedAccount = EmailAccount(
            id: account.id, // Keep same ID
            name: name,
            emailAddress: email,
            accountType: account.accountType,
            exchangeServer: account.accountType == .exchange ? exchangeServer : nil,
            exchangeDomain: account.accountType == .exchange ? exchangeDomain : nil,
            exchangeUsername: account.accountType == .exchange ? username : nil
        )
        
        do {
            // Update password if changed
            if changePassword && !password.isEmpty {
                try KeychainManager.shared.savePassword(password, for: account.emailAddress)
            }
            
            emailManager.updateAccount(updatedAccount)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
