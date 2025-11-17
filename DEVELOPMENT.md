# MentiMail Development Guide

## Projekt Struktúra

```
MentiMail/
├── Sources/
│   ├── App/                    # Alkalmazás belépési pont
│   │   ├── MentiMailApp.swift
│   │   └── MentiMailCommands.swift
│   ├── Models/                 # Adatmodellek
│   │   └── EmailModels.swift
│   ├── Views/                  # SwiftUI nézetek
│   │   ├── ContentView.swift
│   │   ├── SidebarView.swift
│   │   ├── EmailListView.swift
│   │   ├── EmailDetailView.swift
│   │   ├── SettingsView.swift
│   │   ├── AddAccountView.swift
│   │   └── AddSmartFolderView.swift
│   ├── Managers/               # Főbb kezelők
│   │   ├── EmailManager.swift
│   │   ├── StorageManager.swift
│   │   └── KeychainManager.swift
│   ├── Services/               # Email szolgáltatások
│   │   ├── ExchangeService.swift
│   │   └── GmailService.swift
│   └── Utilities/              # Segédfunkciók
│       ├── Extensions.swift
│       ├── PriorityMatrix.swift
│       └── NotificationManager.swift
└── Tests/                      # Unit tesztek
```

## Főbb Funkciók Implementálása

### 1. Exchange Integráció

Az Exchange integráció megvalósításához:

1. **Microsoft Graph API** (ajánlott):
```swift
// Használj Microsoft Authentication Library (MSAL)
// https://github.com/AzureAD/microsoft-authentication-library-for-objc

// Package.swift-hez add hozzá:
.package(url: "https://github.com/AzureAD/microsoft-authentication-library-for-objc", from: "1.2.0")
```

2. **Exchange Web Services (EWS)** (legacy):
- XML-alapú SOAP kérések
- Nehezebb implementálni, de több kontrollt ad

### 2. Gmail Integráció

Gmail API OAuth 2.0 flow:

1. Google Cloud Console-on regisztrálj egy projektet
2. Engedélyezd a Gmail API-t
3. Készíts OAuth 2.0 kliens azonosítót (macOS app)
4. Frissítsd a `GmailService.swift`-ben a kliens ID-t

```swift
// Package.swift-hez add hozzá:
.package(url: "https://github.com/google/GoogleSignIn-iOS", from: "7.0.0")
```

### 3. Smart Folders

A smart folderek automatikus szűrést biztosítanak:

```swift
let urgentFolder = SmartFolder(
    name: "Sürgős emailek",
    rules: [
        FilterRule(field: .priority, condition: .equals, value: "AZONNALI"),
        FilterRule(field: .subject, condition: .contains, value: "sürgős")
    ]
)
```

### 4. Prioritás Rendszer

A Reddit-alapú produktivitási mátrix implementálva van a `PriorityMatrix.swift`-ben:

- **AZONNALI**: Sürgős ÉS fontos → Azonnal cselekedj
- **SÜRGŐS**: Sürgős, de kevésbé fontos → Hamarosan intézd el
- **FONTOS**: Fontos, de nem sürgős → Ütemezd be
- **TODO**: Alacsony prioritás → Delegáld vagy tervezd
- **INFO**: Sem sürgős, sem fontos → Archiváld/töröld

### 5. Snooze Funkció

```swift
emailManager.snoozeEmail(email, until: Date().addingTimeInterval(3600))
```

Értesítés küldése amikor lejár:
```swift
NotificationManager.shared.scheduleSnoozedEmailReminder(email, at: snoozedDate)
```

### 6. Zero Inbox Mód

```swift
appState.isZeroInboxMode = true
```

Ez elrejti az archivált emaileket, így csak a feldolgozandók látszanak.

## Build és Futtatás

### Xcode Projekt Létrehozása

Mivel ez egy Swift Package Manager projekt, két lehetőség van:

**Opció 1: Xcode projekt generálása**
```bash
cd /Users/kasnyiklaszlo/Documents/Documents\ -\ Kasnyík\ MacBook\ Air/_DEV/_MENTIMAIL
swift package generate-xcodeproj
open MentiMail.xcodeproj
```

**Opció 2: Xcode-ban közvetlenül megnyitni**
```bash
open Package.swift
```

### Követelmények

- macOS 13.0 (Ventura) vagy újabb
- Xcode 15.0 vagy újabb
- Swift 5.9 vagy újabb

### Függőségek Hozzáadása

A `Package.swift` fájlban add hozzá a szükséges függőségeket:

```swift
dependencies: [
    .package(url: "https://github.com/AzureAD/microsoft-authentication-library-for-objc", from: "1.2.0"),
    .package(url: "https://github.com/google/GoogleSignIn-iOS", from: "7.0.0")
]
```

## Következő Lépések

1. **Exchange/Gmail API beállítása**: Regisztráld az alkalmazást a megfelelő platformokon
2. **Hitelesítés implementálása**: OAuth flow-k megvalósítása
3. **Email szinkronizáció**: Valós email fetch implementálása
4. **Email küldés**: Send funkció implementálása
5. **Core Data migráció**: UserDefaults helyett Core Data használata nagyobb adatmennyiséghez
6. **Push értesítések**: Háttérben futó email szinkronizáció
7. **Tesztek írása**: Unit és UI tesztek
8. **App Icon**: Professzionális ikon készítése
9. **Lokalizáció**: Több nyelv támogatása

## Optimalizáció M1/M2/M3-ra

Az alkalmazás automatikusan optimalizált Apple Silicon-ra Swift és SwiftUI használatával:

- Natív ARM64 kód
- Metal rendering a SwiftUI-hoz
- Hatékony memóriakezelés
- Combine framework az aszinkron műveletekhez

## Licenc

MIT License - lásd a projekt gyökerében
