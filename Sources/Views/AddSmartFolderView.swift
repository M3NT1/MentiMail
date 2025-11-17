import SwiftUI

struct AddSmartFolderView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var emailManager: EmailManager
    
    @State private var name: String = ""
    @State private var iconName: String = "folder.badge.gearshape"
    @State private var color: String = "blue"
    @State private var rules: [FilterRule] = []
    
    @FocusState private var isNameFocused: Bool
    
    let availableIcons = [
        "folder.badge.gearshape",
        "folder.fill",
        "star.fill",
        "exclamationmark.triangle.fill",
        "checkmark.circle.fill",
        "flag.fill"
    ]
    
    let availableColors = [
        "blue", "red", "orange", "yellow", "green", "purple", "pink", "gray"
    ]
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Új intelligens mappa")
                .font(.title)
                .fontWeight(.bold)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Alap beállítások
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Alap beállítások")
                            .font(.headline)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Mappa neve:")
                            TextField("Írd be a mappa nevét...", text: $name)
                                .textFieldStyle(.roundedBorder)
                                .focused($isNameFocused)
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Ikon:")
                            Picker("", selection: $iconName) {
                                ForEach(availableIcons, id: \.self) { icon in
                                    Image(systemName: icon)
                                        .tag(icon)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Szín:")
                            Picker("", selection: $color) {
                                ForEach(availableColors, id: \.self) { color in
                                    Circle()
                                        .fill(Color(color))
                                        .frame(width: 20, height: 20)
                                        .tag(color)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                    
                    Divider()
                    
                    // Szűrési szabályok
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Szűrési szabályok")
                            .font(.headline)
                        
                        if rules.isEmpty {
                            Text("Nincs szabály hozzáadva")
                                .foregroundColor(.secondary)
                                .italic()
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding()
                        } else {
                            ForEach(rules) { rule in
                                RuleRowView(rule: rule)
                            }
                        }
                        
                        Button(action: addRule) {
                            Label("Szabály hozzáadása", systemImage: "plus.circle")
                        }
                    }
                    
                    Divider()
                    
                    // Előnézet
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Előnézet")
                            .font(.headline)
                        
                        SmartFolderPreview(
                            name: name.isEmpty ? "Új mappa" : name,
                            iconName: iconName,
                            color: color,
                            ruleCount: rules.count
                        )
                    }
                }
                .padding()
            }
            
            HStack {
                Button("Mégse") {
                    dismiss()
                }
                .keyboardShortcut(.escape)
                
                Spacer()
                
                Button("Létrehozás") {
                    createSmartFolder()
                }
                .keyboardShortcut(.return)
                .buttonStyle(.borderedProminent)
                .disabled(name.isEmpty || rules.isEmpty)
            }
            .padding()
        }
        .frame(width: 600, height: 600)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                isNameFocused = true
            }
        }
    }
    
    private func addRule() {
        let newRule = FilterRule(
            field: .subject,
            condition: .contains,
            value: ""
        )
        rules.append(newRule)
    }
    
    private func createSmartFolder() {
        let folder = SmartFolder(
            name: name,
            rules: rules,
            iconName: iconName,
            color: color
        )
        emailManager.addSmartFolder(folder)
        dismiss()
    }
}

// MARK: - Rule Row View

struct RuleRowView: View {
    let rule: FilterRule
    
    var body: some View {
        HStack(spacing: 8) {
            Text(rule.field.rawValue)
                .font(.caption)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.blue.opacity(0.2))
                .foregroundColor(.blue)
                .clipShape(Capsule())
            
            Text(rule.condition.rawValue)
                .font(.caption)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.green.opacity(0.2))
                .foregroundColor(.green)
                .clipShape(Capsule())
            
            Text("'\(rule.value)'")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Smart Folder Preview

struct SmartFolderPreview: View {
    let name: String
    let iconName: String
    let color: String
    let ruleCount: Int
    
    var body: some View {
        HStack {
            Image(systemName: iconName)
                .foregroundColor(Color(color))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.headline)
                
                Text("\(ruleCount) szabály")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }
}
