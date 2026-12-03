<div align="center">

<img src="assets/icon.png" width="88" alt="">

# CS2Peek Macro

**Press F8 in warm-up. Know who you're playing.**

Your whole CS2 lobby on [CS2Peek](https://cs2peek.com), every player on the right Steam account, and the game plan in your Steam chat.

[![Download CS2Peek-Macro.exe](https://img.shields.io/badge/Download-CS2Peek--Macro.exe-e9a23b?style=for-the-badge&labelColor=10151d)](https://github.com/vassilidev/cs2peek-macro/releases/latest/download/CS2Peek-Macro.exe)

<sub>Windows · nothing to install · free and open source</sub>

</div>

<br>

| | |
| :-- | :-- |
| **1 · Run it** | A small window opens. Click **Connect with Steam**. |
| **2 · Show it your scoreboard** | Six clicks, once, in a match with other real players (a community server or Casual works). The window tells you what to click. |
| **3 · Press F8 in warm-up** | Your lobby on [cs2peek.com/live](https://cs2peek.com/live), the game plan from the [CS2Peek bot](https://cs2peek.com/bot) in your Steam chat. |

## Why

CS2 shows names, and names aren't unique: five Steam accounts are called "Deus Vult". The macro opens each enemy's Steam profile from the scoreboard, so CS2Peek knows exactly who you're up against. Your own team is skipped: it's twice as fast, and the enemies are what the game plan is about.

## Safe by design

- **Clicks and key presses only**, the ones you'd do by hand. It never reads or changes the game's memory or files.
- **Talks to cs2peek.com only**: the profile links, and your key, which can only fill your own lobby.
- **Reads the screen like you do**: Windows' own text recognition (offline) finds the players' names and the card's **Profile** button. Nothing on your screen is sent anywhere.
- **One readable file**: [CS2Peek-Macro.ahk](CS2Peek-Macro.ahk), plus [Descolada's OCR library](https://github.com/Descolada/OCR) (MIT) in `Lib/`. Every `.exe` is built from it by GitHub, with its SHA-256 and a signed provenance on the [release](https://github.com/vassilidev/cs2peek-macro/releases/latest).

<details>
<summary><b>Check your download</b></summary>

<br>

Compare with `SHA256SUMS.txt` on the release (also shown on [cs2peek.com/bot](https://cs2peek.com/bot#macro)):

```powershell
Get-FileHash .\CS2Peek-Macro.exe -Algorithm SHA256
```

Prove it was built from this source:

```powershell
gh attestation verify .\CS2Peek-Macro.exe --repo vassilidev/cs2peek-macro
```

Windows may say "unknown publisher" the first time, as the `.exe` isn't code-signed: **More info → Run anyway**. Or install [AutoHotkey v2](https://www.autohotkey.com) and run `CS2Peek-Macro.ahk` itself.

</details>

<details>
<summary><b>Settings</b></summary>

<br>

Nothing to set. For tinkerers, `%APPDATA%\CS2Peek\macro.ini` takes:

```ini
[timing]
board=200       ; ms for the scoreboard to show
overlay=5000    ; ms to wait for a profile to open in the Steam overlay; raise it if one is missed
```

</details>

<br>

<div align="center"><sub>MIT · made for <a href="https://cs2peek.com">cs2peek.com</a></sub></div>
