# Snake für iOS (SwiftUI + automatischer IPA-Build)

Ein natives iOS-Snake-Spiel in **SwiftUI** (ab iOS 16), das ohne Mac über **GitHub Actions** automatisch als unsignierte **`Snake.ipa`** gebaut wird – direkt bereit für **SideStore** oder **LiveContainer**.

## Features
- Natives SwiftUI-Design im Neon-Dark-Mode mit eigenem App-Icon
- **Swipe-Steuerung** auf dem Spielfeld **und** ein-/ausblendbares **D-Pad**
- **3 Geschwindigkeiten** (Gemütlich / Normal / Turbo) + leichte Steigerung pro Apfel
- **Wände-Modus**: Klassisch oder Endlos (durch Wände laufen)
- **Dauerhafter Highscore**, **Haptic Feedback** und automatische Pause beim App-Wechsel

---

## So baust du die `Snake.ipa` kostenlos auf GitHub (ohne Mac)

1. Erstelle auf [github.com/new](https://github.com/new) ein neues Repository (z. B. `SnakeIOS`) und stelle es auf **Public** *(bei öffentlichen Repos sind macOS-Builds kostenlos)*.
2. Lade den gesamten Inhalt dieses Ordners (inklusive des versteckten Ordners `.github/workflows/build-ipa.yml`!) ins Repository hoch – am einfachsten per Git:
   ```bash
   git init
   git add .
   git commit -m "Initial Snake iOS app"
   git branch -M main
   git remote add origin https://github.com/<DEIN-NAME>/SnakeIOS.git
   git push -u origin main
   ```
3. Öffne auf GitHub den Tab **Actions** in deinem Repository. Der Workflow **„Build Snake IPA“** startet automatisch (oder du klickst auf **Run workflow**).
4. Nach ca. **1–2 Minuten** ist der Build fertig (grüner Haken).
5. Klicke auf den Build-Lauf → ganz unten unter **Artifacts** auf **`Snake-IPA`** → ZIP entpacken → darin liegt deine **`Snake.ipa`**.
6. Übertrage `Snake.ipa` auf dein iPhone (z. B. iCloud Drive / Dateien-App) und installiere sie in **SideStore** oder **LiveContainer**.
