# 🚀 Projekt Indítás - Gyors Útmutató

## 1. Xcode Projekt Megnyitása

Nyisd meg a projektet Xcode-ban az alábbi paranccsal:

```bash
cd "/Users/kasnyiklaszlo/Documents/Documents - Kasnyík MacBook Air/_DEV/_MENTIMAIL"
open Package.swift
```

Vagy Xcode-ban:
- File → Open
- Válaszd ki a `Package.swift` fájlt

## 2. Build és Futtatás

1. Várd meg, amíg az Xcode feloldja a csomagfüggőségeket
2. Válaszd ki a "My Mac" target-et
3. Nyomd meg a ▶️ gombot vagy `⌘R`

## 3. Első Lépések az Alkalmazásban

A mock adatokkal már működik az alkalmazás! Kipróbálhatod:

- ✅ Email lista böngészése
- ✅ Prioritás beállítása (AZONNALI, SÜRGŐS, FONTOS, TODO, INFO)
- ✅ Zero Inbox mód kapcsolása
- ✅ Snooze funkció
- ✅ Smart folderek
- ✅ Email részletek megtekintése

## 4. Exchange/Gmail Beállítása (Opcionális - Fejlesztéshez)

### Gmail:
1. [Google Cloud Console](https://console.cloud.google.com/)
2. Új projekt létrehozása
3. Gmail API engedélyezése
4. OAuth 2.0 kliens létrehozása (macOS)
5. Kliens ID frissítése a `GmailService.swift`-ben

### Exchange:
- Microsoft Graph API vagy EWS használata
- Részletek a `DEVELOPMENT.md`-ben

## 📁 Projekt Struktúra

```
MentiMail/
├── Sources/
│   ├── App/              # Alkalmazás belépési pont
│   ├── Models/           # Adatmodellek
│   ├── Views/            # SwiftUI UI
│   ├── Managers/         # Business logic
│   ├── Services/         # Email szolgáltatások
│   └── Utilities/        # Segédfunkciók
├── Tests/                # Unit tesztek
├── Resources/            # Erőforrások
└── Dokumentáció
    ├── README.md         # Ez a fájl
    ├── QUICKSTART.md     # Felhasználói útmutató
    ├── DEVELOPMENT.md    # Fejlesztői dokumentáció
    ├── ARCHITECTURE.md   # Architektúra leírás
    └── TODO.md           # Feladatlista
```

## 🎯 Főbb Funkciók

### ✅ Prioritási Rendszer
- **AZONNALI**: Sürgős ÉS fontos - csináld most!
- **SÜRGŐS**: Sürgős - hamarosan intézd
- **FONTOS**: Nem sürgős de fontos - ütemezd
- **TODO**: Alacsony prioritás - delegáld/tervezd
- **INFO**: Archiválható - töröld vagy archíváld

### 📁 Smart Folderek
Automatikus szűrés szabályok alapján:
- Feladó alapján
- Tárgy alapján
- Prioritás alapján
- Kombinált szabályok

### ⏰ Snooze
Email elhalasztása későbbre:
- 1 óra
- 3 óra
- Holnap reggel
- Jövő hét

### 🎯 Zero Inbox Mód
- Feldolgozott emailek elrejtése
- Csak az aktív inbox látszik
- Motivál a tiszta inbox elérésére

## 🛠️ Technológiák

- **Nyelv**: Swift 5.9+
- **UI**: SwiftUI + AppKit
- **Architektúra**: MVVM
- **Reaktív**: Combine framework
- **Tárolás**: UserDefaults + Keychain
- **Minimum OS**: macOS 13.0 (Ventura)

## 📖 További Dokumentáció

- [**QUICKSTART.md**](QUICKSTART.md) - Felhasználói útmutató
- [**DEVELOPMENT.md**](DEVELOPMENT.md) - Fejlesztői dokumentáció
- [**ARCHITECTURE.md**](ARCHITECTURE.md) - Rendszer architektúra
- [**TODO.md**](TODO.md) - Fejlesztési roadmap

## 🐛 Ismert Korlátozások (Jelenleg)

⚠️ **Mock Mode**: Az alkalmazás jelenleg mock adatokkal működik. A valós Exchange/Gmail integráció fejlesztés alatt áll.

Az alábbiak NEM működnek még:
- ❌ Valós email szinkronizáció
- ❌ Email küldés
- ❌ OAuth bejelentkezés
- ❌ Attachment letöltés

Az alábbiak MŰKÖDNEK:
- ✅ Teljes UI és navigáció
- ✅ Prioritás kezelés
- ✅ Smart folderek
- ✅ Snooze funkció
- ✅ Zero Inbox mód
- ✅ Keresés és szűrés

## 🎨 Képernyőképek (Mock Data)

Az alkalmazás indításakor látni fogsz:
- Sidebar: Fiókok, mappák, smart folderek, prioritások
- Email lista: Mock emailek prioritással
- Email részletek: Teljes email tartalom

## 🚀 Következő Lépések

1. **Most**: Próbáld ki a mock adatokkal
2. **Hamarosan**: Exchange/Gmail API integráció
3. **Később**: Core Data, offline támogatás, ML-alapú prioritás

## ❓ Problémák?

Ha nem fordul vagy nem indul el:
1. Ellenőrizd az Xcode verziót (15.0+)
2. Győződj meg róla, hogy macOS 13.0+ van
3. Tisztítsd a build mappát: Product → Clean Build Folder
4. Zárd be és nyisd újra az Xcode-ot

## 📄 Licenc

MIT License - lásd a [LICENSE](LICENSE) fájlt

---

**Jó kódolást! 💻✨**
