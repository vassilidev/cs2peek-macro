# CS2Peek Macro

**One key in warm-up, and you know who you're playing.** Press F8 in a CS2 match: your whole lobby shows up on [cs2peek.com/live](https://cs2peek.com/live), every player on the right Steam account and the teams exact, and the [CS2Peek bot](https://cs2peek.com/bot) sends the game plan against your enemies to your Steam chat.

For Windows. One small `.exe`, nothing to install.

## Why

CS2's console `status` only lists names, and lots of players share a name (five Steam accounts are called "Deus Vult"). The scoreboard knows the real account behind each row: the macro opens them for you, in about a second each.

## Get started

**1. Download** `CS2Peek-Macro.exe` from the [latest release](https://github.com/vassilidev/cs2peek-macro/releases/latest) and run it. It sits in the system tray (bottom right, next to the clock). Nothing to install: AutoHotkey is built into the `.exe`.

**2. Set up CS2, once:**
- Steam → right-click CS2 → Properties → Launch options: add `-condebug` (CS2 then writes its console to a file the macro reads).
- In CS2's console, type `bind F9 status` (F9 now prints the status).

**3. Get your key:** sign in on [cs2peek.com/bot](https://cs2peek.com/bot#macro) and copy your macro key. The macro asks for it the first time. It can only fill your own lobby.

## The two keys

| Key | When | What it does |
| --- | --- | --- |
| **F7** | Once, the first time (and again if you change resolution) | **Learns your screen.** Where the scoreboard rows are, where "Steam profile" sits in the player menu, where the overlay shows the profile's address. You click six times, it tells you where at the top left. |
| **F8** | Every warm-up | **Sends your lobby.** Prints the status, opens each player's Steam profile from the scoreboard, sends it all to CS2Peek. The result shows at the top left: `10/10 in your lobby`. |

**F7, step by step** (in a match, any mode):

1. Hold **Tab**, right-click to get the cursor, click **your own name** on the scoreboard.
2. Click **Steam profile** in the menu that opens. The Steam overlay opens on your profile.
3. Click the **page address** in the overlay. No address bar? Right-click an empty spot of the page, then click **Copy Page URL**.
4. Close the overlay (**Shift+Tab**), open the scoreboard again, click the **1st player of the top team**.
5. Click the **2nd player of the top team**.
6. Click the **1st player of the bottom team**.

Done: it's saved in `cs2peek.ini` next to the `.exe`. Press **Esc**, then **F8**.

The keys only work while CS2 is the active window. Right-click the tray icon to change your key or quit.

## Try it without a ranked match

- **Practice with bots** (Play → Practice → Competitive): the same 5v5 scoreboard as Premier. Your own profile comes through; bots have no Steam profile and are skipped.
- **Casual**: real players on Valve servers. Press F7 again there first, its scoreboard is longer.

## Settings

In `cs2peek.ini`, next to the `.exe`:

| Setting | Default | |
| --- | --- | --- |
| `[cs2peek] statusKey` | `F9` | The key you bound to `status` |
| `[cs2peek] teams` | `both` | `top` or `bottom` to read one team only, twice as fast |
| `[cs2peek] rows` | `5` | Players per team |
| `[timing] board` `menu` `overlay` `close` | `100` `150` `600` `200` | Waits in milliseconds. Lower them on a fast PC, raise `overlay` if a profile is missed |

## What it does and doesn't do

It presses keys and clicks the way you would, reads the console log CS2 writes with `-condebug`, and sends the status, the profile links and your key to `https://cs2peek.com/api/lobby/scan`. Nothing else, nowhere else.

It doesn't read or change the game's memory or files, inject anything, or record anything outside CS2. Valve's rule against input automation (2024) is about movement and shooting; this only opens menus, during warm-up.

The whole program is [one readable file](CS2Peek-Macro.ahk), about 190 lines of [AutoHotkey](https://www.autohotkey.com).

## Check your download

Every `.exe` is built by GitHub from this repository's source ([workflow](.github/workflows/release.yml)), with pinned, hash-checked AutoHotkey tools. Each release lists its SHA-256 in `SHA256SUMS.txt` (also shown on [cs2peek.com/bot](https://cs2peek.com/bot#macro)):

```powershell
Get-FileHash .\CS2Peek-Macro.exe -Algorithm SHA256
```

and carries a signed build provenance, which proves it came from this source:

```powershell
gh attestation verify .\CS2Peek-Macro.exe --repo vassilidev/cs2peek-macro
```

Windows may show "unknown publisher" the first time (the `.exe` isn't code-signed): **More info → Run anyway**. You'd rather read what you run? Install [AutoHotkey v2](https://www.autohotkey.com) and run `CS2Peek-Macro.ahk` itself.

## License

[MIT](LICENSE)
