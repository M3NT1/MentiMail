# 🚀 MentiMail - Gyors Indítás (Xcode Nélkül)

## ✅ Az Alkalmazás Futtatása

### Egyszerű Módszer (Ajánlott):

```bash
./run.sh
```

Ez automatikusan:
1. Buildeli a projektet (ha szükséges)
2. Elindítja a MentiMail alkalmazást
3. Az ablak megjelenik (nézd a Dock-ot is!)

### Manuális Módszer:

```bash
# 1. Build
swift build

# 2. Futtatás
./.build/arm64-apple-macosx/debug/MentiMail &
```

---

## 📋 Követelmények

✅ **Már megvan:**
- macOS 13.0+ (Ventura)
- Swift 6.2 (telepítve)
- Command Line Tools (telepítve)

❌ **NINCS szükség:**
- Xcode (15+ GB)
- Egyéb IDE-re

---

## 🎯 Első Indítás

1. Nyisd meg a terminált
2. Navigálj a projekt mappájába:
   ```bash
   cd "/Users/kasnyiklaszlo/Documents/Documents - Kasnyík MacBook Air/_DEV/_MENTIMAIL"
   ```
3. Futtasd:
   ```bash
   ./run.sh
   ```
4. Az alkalmazás ablaka megjelenik! 🎉

---

## 🖥️ Mit Látsz?

Az alkalmazás **mock adatokkal** indul:
- 3 teszt email
- 1 teszt Gmail fiók
- 2 smart folder

### Kipróbálható Funkciók:

✅ **Email lista** - Böngészd az emaileket  
✅ **Prioritás beállítás** - Jobb klikk → Prioritás  
✅ **Zero Inbox mód** - Kattints a gombra felül  
✅ **Snooze** - Jobb klikk → Snooze  
✅ **Smart Folderek** - Bal oldali menü  
✅ **Email részletek** - Kattints egy emailre  

---

## ⌨️ Billentyűparancsok

| Billentyű | Funkció |
|-----------|---------|
| `⌘N` | Új email |
| `⌘R` | Válasz |
| `⌘E` | Archiválás |
| `⌘⌫` | Törlés |
| `⌘⇧Z` | Zero Inbox mód |
| `⌘Q` | Kilépés |

---

## 🔄 Újrafordítás

Ha módosítasz a kódon:

```bash
# 1. Töröld a build cache-t
rm -rf .build

# 2. Újrafordítás
swift build

# 3. Futtatás
./run.sh
```

---

## 🐛 Problémák?

### "Permission denied"
```bash
chmod +x run.sh
```

### "No such file or directory"
```bash
# Győződj meg róla, hogy a projekt mappában vagy
pwd
# Kimenet kell legyen: /Users/kasnyiklaszlo/Documents/Documents - Kasnyík MacBook Air/_DEV/_MENTIMAIL
```

### "Build failed"
```bash
# Tisztítsd a build-et
rm -rf .build
swift build
```

### "Ablak nem jelenik meg"
- Nézd meg a Dock-ot (lehet ott van az ikon)
- Command+Tab-bal váltogass alkalmazások között
- Activity Monitor-ban keresd: "MentiMail"

---

## 📚 További Dokumentáció

- [QUICKSTART.md](QUICKSTART.md) - Felhasználói útmutató
- [DEVELOPMENT.md](DEVELOPMENT.md) - Fejlesztői infók
- [ARCHITECTURE.md](ARCHITECTURE.md) - Rendszer felépítés

---

## 🎉 Élvezd!

Most már futtathatod a MentiMail-t **Xcode nélkül**!

Az alkalmazás teljesen működőképes mock móddal.  
A valós Exchange/Gmail integráció fejlesztés alatt áll.

**Jó emailezést! 📧✨**
