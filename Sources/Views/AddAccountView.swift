import SwiftUI

struct AddAccountView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var emailManager: EmailManager
    
    @State private var accountType: AccountType = .gmail
    @State private var name: String = ""
    @State private var email: String = ""
    @State private var password: String = ""
    
    // Exchange specific
    @State private var exchangeServer: String = ""
    @State private var exchangeDomain: String = ""
    @State private var username: String = ""
    
    @State private var showError = false
    @State private var errorMessage = ""
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case name, email, server, domain, username, password
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Új fiók hozzáadása")
                .font(.title)
                .fontWeight(.bold)
            
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Fiók típusa:")
                        .font(.headline)
                    
                    Picker("", selection: $accountType) {
                        ForEach(AccountType.allCases, id: \.self) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Divider()
                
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
                }
                
                if accountType == .exchange {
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
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Jelszó:")
                    SecureField("", text: $password)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .password)
                }
                
                if accountType == .gmail {
                    Text("Megjegyzés: A Gmail OAuth 2.0 hitelesítést használ. Kattintson a Hozzáadás gombra a böngésző megnyitásához.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.top, 8)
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
                
                Button("Hozzáadás") {
                    addAccount()
                }
                .keyboardShortcut(.return)
                .buttonStyle(.borderedProminent)
                .disabled(!isFormValid)
            }
            .padding()
        }
        .frame(width: 500, height: accountType == .exchange ? 600 : 500)
        .onAppear {
            // Auto-focus first field when dialog appears
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                focusedField = .name
            }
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
        
        if accountType == .exchange {
            return !exchangeServer.isEmpty && !username.isEmpty && !password.isEmpty
        }
        
        return true
    }
    
    private func addAccount() {
        let account = EmailAccount(
            name: name,
            emailAddress: email,
            accountType: accountType,
            exchangeServer: accountType == .exchange ? exchangeServer : nil,
            exchangeDomain: accountType == .exchange ? exchangeDomain : nil,
            exchangeUsername: accountType == .exchange ? username : nil
        )
        
        do {
            let passwordToSave = accountType == .exchange ? password : "" // For Gmail, OAuth handles auth
            try emailManager.addAccount(account, password: passwordToSave)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}
