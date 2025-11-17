# MentiMail - Gyors Útmutató

## Első Indítás

### 1. Projekt Megnyitása

```bash
cd "/Users/kasnyiklaszlo/Documents/Documents - Kasnyík MacBook Air/_DEV/_MENTIMAIL"
open Package.swift
```

Vagy Xcode-ban: File → Open → válaszd ki a `Package.swift` fájlt

### 2. Email Fiók Hozzáadása

#### Gmail Fiók:
1. Kattints a `+` gombra a bal oldali sávban
2. Válaszd a "Gmail" típust
3. Add meg az email címedet
4. Kattints "Hozzáadás" - OAuth flow indul (produkció esetén)

**Fontos**: Fejlesztési fázisban a Gmail OAuth még nincs konfigurálva. Ehhez:
- Google Cloud Console-on regisztrálj egy projektet
- Engedélyezd a Gmail API-t
- Készíts OAuth 2.0 kliens azonosítót
- Frissítsd a kliens ID-t a `GmailService.swift`-ben

#### Exchange Fiók:
1. Kattints a `+` gombra
2. Válaszd az "Exchange" típust
3. Töltsd ki az adatokat:
   - **Exchange szerver**: pl. `mail.cegem.hu`
   - **Domain**: pl. `CEGEM` (opcionális)
   - **Felhasználónév**: `felhasznalo.nev`
   - **Email cím**: `felhasznalo@cegem.hu`
   - **Jelszó**: fiók jelszó
4. Kattints "Hozzáadás"

### 3. Intelligens Mappák Létrehozása

1. Menj a Beállítások → Intelligens mappák fülre
2. Kattints "Új intelligens mappa"
3. Add meg a nevet (pl. "Sürgős feladatok")
4. Adj hozzá szabályokat:
   - Mező: Prioritás
   - Feltétel: Egyenlő
   - Érték: SÜRGŐS
5. Válassz ikont és színt
6. Kattints "Létrehozás"

### 4. Email Prioritás Beállítása

Két módszer:

**Kézi beállítás**:
1. Jobb klikk az emailen
2. Prioritás → válassz egyet:
   - **AZONNALI**: Azonnal intézendő
   - **SÜRGŐS**: Hamarosan intézendő
   - **FONTOS**: Ütemezendő
   - **TODO**: Tervezendő/delegálandó
   - **INFO**: Archivált/törölhető

**Automatikus (fejlesztés alatt)**:
A `PriorityMatrix` automatikusan értékeli az emaileket kulcsszavak alapján.

### 5. Snooze Használata

1. Jobb klikk az emailen
2. Snooze → válassz időpontot:
   - 1 óra
   - 3 óra
   - Holnap reggel
   - Jövő hét hétfő
3. Az email eltűnik, és a megadott időben újra megjelenik értesítéssel

### 6. Zero Inbox Mód

**Aktiválás**:
- Kattints a "Zero Inbox" gombra a felső eszköztáron
- Vagy: ⌘⇧Z billentyűkombináció

**Mit csinál**:
- Elrejti az archivált emaileket
- Csak a feldolgozatlan emailek látszanak
- Motivál a tiszta inbox elérésére

**Email archiválása**:
- Jobb klikk → Archiválás
- Vagy: ⌘E billentyűkombináció

## Billentyűparancsok

| Parancs | Funkció |
|---------|---------|
| ⌘N | Új email |
| ⌘R | Válasz |
| ⌘⇧F | Továbbítás |
| ⌘E | Archiválás |
| ⌘⌫ | Törlés |
| ⌘⇧Z | Zero Inbox mód kapcsoló |

## Produktivitási Mátrix

A Reddit-alapú rendszer 4 kvadránsba sorolja az emaileket:

```
         Fontos
           ↑
    Q2     |     Q1
  FONTOS   |  AZONNALI
(Ütemezd)  | (Csináld most)
-----------|------------
    Q4     |     Q3
   INFO    |   SÜRGŐS
(Archivált)| (Delegáld)
           |
      Nem sürgős → Sürgős
```

**Q1 (AZONNALI)**: Sürgős ÉS fontos - Csináld most!
**Q2 (FONTOS)**: Nem sürgős, de fontos - Ütemezd be
**Q3 (SÜRGŐS)**: Sürgős, de nem fontos - Delegáld
**Q4 (INFO)**: Sem sürgős, sem fontos - Archiváld/töröld

## Tippek

### Hatékony Email Kezelés

1. **Reggel**: Nézd át az AZONNALI és SÜRGŐS emaileket
2. **Délután**: Foglalkozz a FONTOS emailekkel
3. **Este**: Archivált az INFO emaileket

### Smart Folder Ötletek

- **VIP személyek**: Feladó tartalmazza → `vezeto@`, `igazgato@`
- **Projekt emailek**: Tárgy tartalmazza → `[Projekt X]`
- **Olvasatlan sürgősek**: Prioritás = SÜRGŐS ÉS olvasatlan

### Zero Inbox Stratégia

1. Minden új emailt azonnal kategorizálj (prioritás)
2. Ha 2 percnél kevesebb → intézd el azonnal és archiváld
3. Ha több idő kell → állíts be snooze-t vagy prioritást
4. Naponta célozz meg üres inboxot

## Hibaelhárítás

### Nem tölti be az emaileket
- Ellenőrizd a fiók beállításokat
- Nézd meg a jelszót (Keychain Access-ben)
- Próbáld újra hozzáadni a fiókot

### Értesítések nem működnek
- Rendszerbeállítások → Értesítések → MentiMail → engedélyezd

### Snooze nem jelenik meg újra
- Ellenőrizd az értesítési engedélyeket
- Nézd meg a rendszeridőt

## Következő Funkciók (Fejlesztés Alatt)

- [ ] Valós Exchange/Gmail szinkronizáció
- [ ] Email küldés
- [ ] Csatolmány kezelés
- [ ] Keresés fejlesztése
- [ ] Témák (light/dark)
- [ ] iCloud szinkronizáció
- [ ] iPad verzió

## Támogatás

Problémák esetén nyiss egy issue-t a GitHub repository-ban vagy írj emailt.

Jó emailezést! 📧✨
