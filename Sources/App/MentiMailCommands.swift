import SwiftUI

struct MentiMailCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Új Email") {
                // TODO: Implement compose new email
            }
            .keyboardShortcut("n", modifiers: [.command])
        }
        
        CommandMenu("Email") {
            Button("Válasz") {
                // TODO: Reply
            }
            .keyboardShortcut("r", modifiers: [.command])
            
            Button("Továbbítás") {
                // TODO: Forward
            }
            .keyboardShortcut("f", modifiers: [.command, .shift])
            
            Divider()
            
            Button("Archiválás") {
                // TODO: Archive
            }
            .keyboardShortcut("e", modifiers: [.command])
            
            Button("Törlés") {
                // TODO: Delete
            }
            .keyboardShortcut(.delete, modifiers: [.command])
            
            Divider()
            
            Menu("Prioritás beállítása") {
                Button("AZONNALI") { /* TODO */ }
                Button("SÜRGŐS") { /* TODO */ }
                Button("FONTOS") { /* TODO */ }
                Button("TODO") { /* TODO */ }
                Button("INFO") { /* TODO */ }
            }
            
            Menu("Snooze") {
                Button("1 óra múlva") { /* TODO */ }
                Button("3 óra múlva") { /* TODO */ }
                Button("Holnap reggel") { /* TODO */ }
                Button("Jövő hét") { /* TODO */ }
                Button("Egyéni...") { /* TODO */ }
            }
        }
        
        CommandMenu("Nézet") {
            Toggle("Zero Inbox mód", isOn: .constant(false))
                .keyboardShortcut("z", modifiers: [.command, .shift])
        }
    }
}
