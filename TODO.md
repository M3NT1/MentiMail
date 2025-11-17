# MentiMail - Fejlesztési TODO Lista

## ✅ Kész Funkciók

- [x] Projekt alapstruktúra
- [x] SwiftUI-based modern UI
- [x] Email modellek és adatstruktúrák
- [x] Prioritási rendszer (AZONNALI, SÜRGŐS, FONTOS, TODO, INFO)
- [x] Smart Folders keretrendszer
- [x] Snooze funkció
- [x] Zero Inbox mód
- [x] Keychain integráció jelszavakhoz
- [x] UserDefaults alapú tárolás
- [x] Értesítési rendszer
- [x] Reddit productivity matrix implementáció
- [x] Mock adatok teszteléshez

## 🚧 Folyamatban

### Exchange Integráció
- [ ] Microsoft Graph API integráció
  - [ ] OAuth 2.0 flow
  - [ ] Access token kezelés
  - [ ] Token refresh
- [ ] Email fetch Exchange-ről
- [ ] Email küldés Exchange-en keresztül
- [ ] Attachment letöltés
- [ ] Mappa szinkronizáció

### Gmail Integráció  
- [ ] Google OAuth 2.0 setup
  - [ ] Google Cloud Console projekt
  - [ ] OAuth kliens ID generálás
  - [ ] Redirect URL konfiguráció
- [ ] Gmail API integráció
  - [ ] Email fetch Gmail-ről
  - [ ] Email küldés Gmail-en keresztül
  - [ ] Label kezelés
  - [ ] Attachment letöltés

## 📋 Tervezett Funkciók

### Email Kezelés
- [ ] Email válasz írása
- [ ] Email továbbítása
- [ ] Tömeges műveletek (több email kijelölése)
- [ ] Email szűrés és keresés fejlesztése
- [ ] Attachment preview
- [ ] Inline képek megjelenítése
- [ ] HTML email formázás javítása
- [ ] Draft (piszkozat) mentés
- [ ] Signature (aláírás) kezelés

### Smart Folders Fejlesztés
- [ ] Visual rule builder (drag & drop)
- [ ] OR logika támogatása (jelenleg csak AND)
- [ ] Reguláris kifejezés támogatás
- [ ] Mentett keresések → Smart Folder konverzió
- [ ] Smart Folder szín és ikon testreszabása

### Prioritási Rendszer
- [ ] Automatikus prioritás javaslat machine learning-gel
- [ ] VIP lista kezelése
- [ ] Projekthez kötött prioritások
- [ ] Prioritási statisztikák
- [ ] Eisenhower mátrix vizualizáció

### Snooze Továbbfejlesztés
- [ ] Egyéni snooze idő picker
- [ ] Recurring snooze (ismétlődő)
- [ ] Snooze történet nézet
- [ ] Snooze törlése/módosítása

### Zero Inbox
- [ ] Napi/heti archív statisztikák
- [ ] Gamification (pontok, streak-ek)
- [ ] Inbox Zero achievement-ek
- [ ] Archívum böngészése

### UI/UX Fejlesztések
- [ ] Dark mode támogatás
- [ ] Testreszabható témák
- [ ] Font méret beállítások
- [ ] Compakt/kényelmes nézet váltás
- [ ] Email előnézet panel méretezése
- [ ] Gyorsbillentyűk testreszabása
- [ ] Toolbar testreszabása

### Teljesítmény Optimalizáció
- [ ] Core Data migráció (UserDefaults helyett)
- [ ] Background sync
- [ ] Incremental email loading (pagination)
- [ ] Image caching
- [ ] Offline mód
- [ ] Delta sync (csak változások letöltése)

### Biztonsági Funkciók
- [ ] End-to-end encryption opció
- [ ] Secure deletion
- [ ] Auto-lock timeout
- [ ] TouchID/FaceID integráció
- [ ] App-specifikus jelszavak támogatása

### Integr��ciók
- [ ] Calendar integráció (meeting felismerés)
- [ ] Contacts integráció
- [ ] Reminders integráció (TODO → Reminder)
- [ ] Siri Shortcuts
- [ ] Widget support
- [ ] Apple Watch companion app

### Produktivitás
- [ ] Email templates
- [ ] Quick replies
- [ ] Canned responses
- [ ] Follow-up reminders
- [ ] Read receipt tracking
- [ ] Delivery tracking
- [ ] Bulk actions
- [ ] Rules automation

### Beállítások
- [ ] Import/Export beállítások
- [ ] Több fiók sync beállítások
- [ ] Notification customization
- [ ] Signature editor
- [ ] Auto-reply (vacation responder)

### Analitika & Insights
- [ ] Email volume charts
- [ ] Response time analytics
- [ ] Sender statistics
- [ ] Priority distribution
- [ ] Productivity reports
- [ ] Time tracking

## 🐛 Ismert Problémák

- [ ] Email body HTML rendering fejlesztése
- [ ] Large attachment handling
- [ ] Memory optimization nagy email listák esetén
- [ ] Network error handling javítása

## 🧪 Tesztelés

- [ ] Unit tesztek minden manager osztályhoz
- [ ] UI tesztek főbb flow-khoz
- [ ] Integration tesztek API-khoz
- [ ] Performance tesztek
- [ ] Accessibility tesztek
- [ ] Localization tesztek

## 📱 Platform Bővítés

- [ ] iPadOS optimalizáció
- [ ] iOS verzió (iPhone)
- [ ] Catalyst support vizsgálata
- [ ] CloudKit sync eszközök között

## 📚 Dokumentáció

- [ ] API dokumentáció generálása
- [ ] Felhasználói kézikönyv
- [ ] Video tutorial készítése
- [ ] Troubleshooting guide
- [ ] Contributing guidelines
- [ ] Code of conduct

## 🚀 Release Előkészítés

- [ ] App Icon design
- [ ] Splash screen
- [ ] App Store képernyőképek
- [ ] Marketing leírás
- [ ] Privacy policy
- [ ] Terms of service
- [ ] App Store submission

## 🎯 Roadmap

### v1.0 (MVP)
- Exchange és Gmail alap integráció
- Email olvasás és írás
- Prioritás rendszer
- Smart Folders
- Zero Inbox mód

### v1.1
- Snooze fejlesztések
- Attachment kezelés
- Offline támogatás
- Dark mode

### v1.2
- Calendar integráció
- Siri Shortcuts
- Widgets
- Performance optimalizációk

### v2.0
- Machine learning prioritás
- iPad támogatás
- Cloud sync
- Advanced analytics

---

**Prioritás jelölések:**
- 🔴 Kritikus (MVP-hez kell)
- 🟡 Fontos (1.x verzióhoz)
- 🟢 Nice to have (2.x verzióhoz)
