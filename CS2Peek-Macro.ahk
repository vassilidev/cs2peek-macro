; CS2Peek Macro: press F8 in a CS2 warm-up and your lobby goes to cs2peek.com/live. It opens each scoreboard row's Steam
; profile, so every player is the right account and the teams are exact; the CS2Peek bot then sends the game plan to
; your Steam chat. Clicks and key presses only: it never reads or changes the game's memory or files, and it only talks
; to cs2peek.com.
#Requires AutoHotkey v2.0
#SingleInstance Force
;@Ahk2Exe-SetName CS2Peek Macro
;@Ahk2Exe-SetDescription CS2Peek Macro
;@Ahk2Exe-SetCopyright MIT License
;@Ahk2Exe-SetVersion 1.8.0
;@Ahk2Exe-SetMainIcon cs2peek.ico

VERSION := "1.8.0"
SITE := "https://cs2peek.com"
KEY_RE := "^7656119\d{10}\.[\w-]{22}$"
DirCreate A_AppData "\CS2Peek"
INI := A_AppData "\CS2Peek\macro.ini"
LOGFILE := A_AppData "\CS2Peek\debug.log"
; A screenshot at each step of the last run, learning or debug session: Debug, shots.
SHOTS := A_AppData "\CS2Peek\shots"
shotCount := 0
STARTUP := A_Startup "\CS2Peek Macro.lnk"
; CS2's scoreboard and the Steam overlay, measured on real screenshots (1280x960): the card a click opens is centred on
; the click, with Profile 129 px left of it and 66 px below; rows are 23 px apart. Kept relative to the game like learned
; positions, so F8 works without learning; F7 replaces them with the player's own.
; Where rows are clicked: the name column, where the card opens centred on the click (near the scoreboard's edges it
; doesn't follow the click any more).
CARD_X := -0.10417
DEFAULTS := Map("x", -0.17708, "menuX", -0.31146, "menuY", 0.06875, "urlX", 0.0625, "urlY", 0.09896, "copyMenu", 0, "copyX", 0.0625, "copyY", 0.09896, "top", 0.38229, "step", 0.02396, "bottom", 0.60625)
; busy: learning or reading the scoreboard, when Esc stops it.
busy := false, stop := false
; Learnings from before 1.4.0 could come from the player's own card (other buttons): the measured defaults are better.
if Setting("screen", "top") != "" && Setting("screen", "learnedWith") = ""
    IniDelete INI, "screen"

CoordMode "Mouse", "Screen"
CoordMode "Pixel", "Screen"
SendMode "Event"
; Games miss inputs sent faster than a frame.
SetKeyDelay 20, 20
SetMouseDelay 20

if !A_IsCompiled && FileExist(A_ScriptDir "\cs2peek.ico")
    TraySetIcon A_ScriptDir "\cs2peek.ico"
A_IconTip := "CS2Peek Macro: F8 in a CS2 warm-up"
A_TrayMenu.Delete()
A_TrayMenu.Add("Open CS2Peek Macro", (*) => win.Show())
A_TrayMenu.Add("Show me my scoreboard again", (*) => Learn())
A_TrayMenu.Add("Debug session", (*) => DebugSession())
A_TrayMenu.Add("Debug log", (*) => OpenLog())
A_TrayMenu.Add()
A_TrayMenu.Add("Quit", (*) => ExitApp())
A_TrayMenu.Default := "Open CS2Peek Macro"
A_TrayMenu.ClickCount := 1

; The window: two steps with a check mark when done, then the keys.
win := Gui("-MaximizeBox", "CS2Peek Macro")
win.MarginX := 22, win.MarginY := 18
win.SetFont("s16 bold", "Segoe UI")
win.Add("Text", , "CS2Peek Macro")
win.SetFont("s10 norm")
win.Add("Text", "w420 c666666", "Your whole CS2 lobby on cs2peek.com, every player on the right account, and the game plan in your Steam chat.")
accountTitle := Step(&accountBtn, &accountInfo, (*) => Connect())
screenTitle := Step(&screenBtn, &screenInfo, (*) => Learn())
win.SetFont("s11 bold")
win.Add("Text", "xm y+16 w420", "3.  In CS2")
win.SetFont("s10 norm")
win.Add("Text", "xm w420", "F8   send your lobby, in warm-up`nF7   show me your scoreboard again`nEsc   stop")
lastRun := win.Add("Text", "xm y+8 w420 c666666", "")
withWindows := win.Add("Checkbox", "xm y+12", "Open with Windows, in the tray next to the clock")
withWindows.Value := FileExist(STARTUP) ? 1 : 0
withWindows.OnEvent("Click", (ctrl, *) => OpenWithWindows(ctrl.Value))
footer := win.Add("Link", "xm y+16", '<a href="https://cs2peek.com/live">Your lobby</a>     <a href="https://github.com/vassilidev/cs2peek-macro">How it works</a>     <a id="update">Check for updates</a>     Debug: <a id="debug">session</a> · <a id="log">log</a> · <a id="shots">shots</a>')
footer.OnEvent("Click", (ctrl, id, href) => id = "log" ? OpenLog() : id = "update" ? Update(true) : id = "debug" ? DebugSession() : id = "shots" ? OpenShots() : Run(href))
updateInfo := win.Add("Text", "xm y+6 w420 c999999", "v" VERSION)
win.OnEvent("Close", (*) => (win.Hide(), TrayTip("Still here, next to the clock. F8 in a CS2 warm-up.", "CS2Peek Macro")))

; In game: one line near the bottom of the screen that clicks go through.
banner := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20")
banner.BackColor := "10151D"
banner.MarginX := 18, banner.MarginY := 10
banner.SetFont("s12 bold cE9A23B", "Segoe UI")
; Two lines, so no step is cut off.
bannerText := banner.Add("Text", "w980 r2 Center")

Refresh()
; Started with Windows: straight to the tray.
if !(A_Args.Length && A_Args[1] = "/tray")
    win.Show()
SetTimer Update, -1500
if Setting("cs2peek", "askedStartup") = ""
    SetTimer AskStartup, -800

#HotIf busy
Esc::Halt()
#HotIf WinActive("ahk_exe cs2.exe") && !busy
F8::Lobby()
F7::Record()
#HotIf

Step(&btn, &info, onClick) {
    win.SetFont("s11 bold")
    title := win.Add("Text", "xm y+16 w260")
    win.SetFont("s10 norm")
    btn := win.Add("Button", "x+10 yp-3 w150 h30")
    btn.OnEvent("Click", onClick)
    info := win.Add("Text", "xm w420 c666666")
    return title
}

Refresh() {
    linked := RegExMatch(Setting("cs2peek", "key"), KEY_RE)
    accountTitle.Text := (linked ? "✓  " : "1.  ") "Your CS2Peek account"
    accountBtn.Text := linked ? "Reconnect" : "Connect with Steam"
    accountInfo.Text := linked ? "Connected." : "Opens your browser to sign in through Steam, once."
    learned := Setting("screen", "top") != ""
    screenTitle.Text := "✓  Your scoreboard"
    screenBtn.Text := learned ? "Show it again" : "Show me"
    screenInfo.Text := learned ? "Learned from your screen. Show it again (F7 in CS2) if you change resolution or a profile is missed." : "Ready as is. If F8 misses profiles, show it your screen: six clicks in a match with other real players (F7 in CS2)."
}

Setting(section, k, default := "") => IniRead(INI, section, k, default)

AskStartup() {
    IniWrite 1, INI, "cs2peek", "askedStartup"
    if MsgBox("Open CS2Peek Macro when Windows starts? It waits in the tray, next to the clock, ready for F8.", "CS2Peek Macro", "YesNo Iconi") = "Yes"
        OpenWithWindows(true)
}

OpenWithWindows(on) {
    if on
        FileCreateShortcut A_ScriptFullPath, STARTUP, A_ScriptDir, "/tray", "CS2Peek Macro"
    else if FileExist(STARTUP)
        FileDelete STARTUP
    withWindows.Value := on ? 1 : 0
}

; A newer release on GitHub replaces this .exe once its SHA-256 matches the release's list, then restarts it: at start,
; every 6 hours and on "Check for updates". Settings live in AppData, so nothing is lost.
Update(manual := false) {
    if !A_IsCompiled
        return manual ? Note("This is the .ahk: get the new version from GitHub.") : ""
    if busy
        return SetTimer(Update, -60000)
    SetTimer Update, -21600000
    try FileDelete A_ScriptFullPath ".old"
    try {
        Note("Checking for updates…")
        res := Http("GET", "https://api.github.com/repos/vassilidev/cs2peek-macro/releases/latest")
        if !RegExMatch(res.ResponseText, '"tag_name":\s*"v([\d.]+)"', &t)
            throw Error("GitHub answered " res.Status)
        latest := t[1]
        if VerCompare(latest, VERSION) <= 0
            return Note("v" VERSION ", up to date.")
        base := "https://github.com/vassilidev/cs2peek-macro/releases/download/v" latest
        if !RegExMatch(Http("GET", base "/SHA256SUMS.txt").ResponseText, "m)^([0-9a-f]{64})\s+CS2Peek-Macro\.exe", &sum)
            throw Error("no SHA-256 on the v" latest " release")
        Note("Updating to v" latest "…")
        tmp := A_Temp "\CS2Peek-Macro-" latest ".exe"
        Download base "/CS2Peek-Macro.exe", tmp
        if Sha256(tmp) != sum[1] {
            FileDelete tmp
            throw Error("the v" latest " download doesn't match its SHA-256")
        }
        ; A running .exe can be renamed, not overwritten.
        FileMove A_ScriptFullPath, A_ScriptFullPath ".old"
        FileMove tmp, A_ScriptFullPath
        Trace("Updated to v" latest)
        Run '"' A_ScriptFullPath '"'
        ExitApp
    } catch as e {
        Trace("Update failed: " e.Message)
        Note("Couldn't update (" e.Message "). Download it again from cs2peek.com/bot.")
    }
}

Note(text) => updateInfo.Text := text

Sha256(path) {
    out := A_Temp "\cs2peek-sha256.txt"
    RunWait A_ComSpec ' /c certutil -hashfile "' path '" SHA256 > "' out '"', , "Hide"
    text := FileRead(out)
    FileDelete out
    return RegExMatch(text, "m)^\s*([0-9a-fA-F ]{64,95})\s*$", &m) ? StrLower(StrReplace(m[1], " ")) : ""
}

Halt() {
    global stop := true
}

; What the macro saw and did, for a bug report: Debug log in the window or the tray menu.
Trace(text) {
    try FileAppend FormatTime(, "HH:mm:ss") "  " text "`n", LOGFILE, "UTF-8"
}

OpenShots() {
    DirCreate SHOTS
    Run SHOTS
}

ShotsReset() {
    global shotCount := 0
    try DirDelete SHOTS, true
    DirCreate SHOTS
}

; The whole screen as a JPEG in the shots folder, named after the step, and its name in the log.
Shot(name) {
    static token := 0
    global shotCount
    if !token {
        DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
        si := Buffer(24, 0)
        NumPut("UInt", 1, si)
        DllCall("gdiplus\GdiplusStartup", "Ptr*", &token, "Ptr", si, "Ptr", 0)
    }
    shotCount += 1
    file := Format("{:03}", shotCount) "-" name ".jpg"
    w := A_ScreenWidth, h := A_ScreenHeight
    sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
    hbm := DllCall("CreateCompatibleBitmap", "Ptr", sdc, "Int", w, "Int", h, "Ptr")
    old := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
    DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", 0, "Int", 0, "UInt", 0x40CC0020)
    DllCall("SelectObject", "Ptr", mdc, "Ptr", old)
    bmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "Ptr", hbm, "Ptr", 0, "Ptr*", &bmp)
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "Str", "{557CF401-1A04-11D3-9A73-0000F81EF32E}", "Ptr", clsid)
    DllCall("gdiplus\GdipSaveImageToFile", "Ptr", bmp, "Str", SHOTS "\" file, "Ptr", clsid, "Ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bmp)
    DllCall("DeleteObject", "Ptr", hbm)
    DllCall("DeleteDC", "Ptr", mdc)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    Trace("    shot " file)
}

OpenLog() {
    if !FileExist(LOGFILE)
        FileAppend "CS2Peek Macro " VERSION ": nothing logged yet.`n", LOGFILE, "UTF-8"
    Run LOGFILE
}

Say(text, ms := 0) {
    bannerText.Value := text
    banner.Show("NoActivate xCenter y" (A_ScreenHeight - 150) " AutoSize")
    WinSetTransparent 235, banner
    SetTimer HideBanner, ms ? -ms : 0
}

HideBanner() => banner.Hide()

Http(method, url, body := "") {
    req := ComObject("WinHttp.WinHttpRequest.5.1")
    req.SetTimeouts(5000, 5000, 10000, 60000)
    req.Open(method, url, false)
    req.SetRequestHeader("Content-Type", "application/json")
    req.SetRequestHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) CS2PeekMacro/" VERSION)
    req.Send(body)
    return req
}

; Connect with Steam: the browser signs in on cs2peek.com with a one-time code, and the macro asks for its key meanwhile.
Connect() {
    buf := Buffer(16)
    DllCall("advapi32\SystemFunction036", "Ptr", buf, "UInt", 16)
    code := ""
    loop 16
        code .= Format("{:02x}", NumGet(buf, A_Index - 1, "UChar"))
    global waitCode := code, waitUntil := A_TickCount + 600000
    accountInfo.Text := "Sign in through Steam in your browser, then come back here…"
    Run SITE "/api/macro/connect?code=" code
    SetTimer CheckConnect, 2000
}

CheckConnect() {
    if A_TickCount > waitUntil {
        SetTimer CheckConnect, 0
        return Refresh()
    }
    try req := Http("GET", SITE "/api/macro/key?code=" waitCode)
    catch
        return
    if req.Status != 200 || !RegExMatch(req.ResponseText, '"key":"(7656119\d{10}\.[\w-]{22})"', &m)
        return
    SetTimer CheckConnect, 0
    IniWrite m[1], INI, "cs2peek", "key"
    Trace("Connected " SubStr(m[1], 1, 17))
    Refresh()
    win.Show()
}

Learn() {
    steps := "
    (
In CS2, in a match with other real players (a community server, Casual, or your next warm-up): it learns on another player's card. Each click you make beeps; two beeps when it's done. Esc stops.

1.  Hold Tab, right-click to get the mouse, then LEFT-click the NAME of another player (not yours): their card opens.
2.  LEFT-click “Profile” on the card (the first button): the Steam overlay opens.
3.  LEFT-click the page address at the top of the overlay.
     No address bar? Right-click the page, then left-click “Copy Page URL”.
4.  Close the overlay (Shift+Tab). Hold Tab, right-click, then LEFT-click the NAME of player 1 of the top team.
5.  LEFT-click the NAME of player 5 of the top team.
6.  LEFT-click the NAME of player 1 of the bottom team.

          Top team        player 1   ← step 4
                                player 2
                                player 3
                                player 4
                                player 5   ← step 5
          Bottom team    player 1   ← step 6

From step 4, only where you click counts: nothing opens on a bot, that's fine.

Click OK, then go to CS2: each step shows at the bottom of the screen. Later, F7 in CS2 does this again.
    )"
    if MsgBox(steps, "Show me your scoreboard", "OKCancel Iconi") != "OK"
        return
    win.Hide()
    SetTimer WaitForGame, 250
}

WaitForGame() {
    if !WinActive("ahk_exe cs2.exe")
        return
    SetTimer WaitForGame, 0
    Record()
}

; A guided session for a bug report: it logs this setup (Windows' resolution, the CS2 window, CS2's video settings) and
; where each card and button really is, clicking names at both ends, on several rows and on the player's own card, with a
; Steam screenshot (F12) of each card. Then Debug log.
DebugSession() {
    if MsgBox("In CS2, in a match with other real players: follow the steps at the bottom of the screen (13 clicks). Each click beeps, Esc stops. It also takes a Steam screenshot (F12) of each card.`n`nThen open Debug log in this window and send it, with the screenshots if you can.", "Debug session", "OKCancel Iconi") != "OK"
        return
    win.Hide()
    SetTimer DebugWait, 250
}

DebugWait() {
    if !WinActive("ahk_exe cs2.exe")
        return
    SetTimer DebugWait, 0
    DebugRun()
}

DebugRun() {
    global busy := true, stop := false
    ShotsReset()
    g := Game()
    Trace("=== Debug session, macro " VERSION)
    Trace("Windows " A_ScreenWidth "x" A_ScreenHeight " at " A_ScreenDPI " dpi, CS2 client " g.w "x" g.h " at " g.x "," g.y ", style " Format("0x{:X}", WinGetStyle("ahk_exe cs2.exe")))
    Trace("CS2 video: " VideoSettings())
    reopen := "Close the overlay (Shift+Tab), hold Tab, right-click, then "
    steps := [
        "Hold Tab, right-click for the mouse, then LEFT-click the START (left end) of the NAME of player 1 of the TOP team",
        "LEFT-click  Profile  on the card",
        "LEFT-click the page address at the top of the overlay",
        reopen "LEFT-click the END (right end) of the NAME of player 1 of the TOP team",
        "LEFT-click  Profile  on the card",
        reopen "LEFT-click the NAME of player 5 of the TOP team",
        "LEFT-click  Profile  on the card",
        reopen "LEFT-click the NAME of player 1 of the BOTTOM team",
        "LEFT-click  Profile  on the card",
        reopen "LEFT-click the NAME of player 5 of the BOTTOM team",
        "LEFT-click  Profile  on the card",
        reopen "LEFT-click YOUR own name",
        "LEFT-click  Profile  on YOUR card",
    ]
    try {
        for i, step in steps {
            NextClick(g, "Debug " i "/" steps.Length "   " step)
            if InStr(step, "NAME") || InStr(step, "own name") {
                Sleep 700
                Send "{F12}"
            }
        }
    } catch {
        busy := false
        Trace("=== Debug session stopped")
        return Say("Debug session stopped.", 4000)
    }
    busy := false
    Trace("=== Debug session done")
    Say("Debug session done: open CS2Peek Macro, Debug log, and send it.", 8000)
}

; CS2's video settings (resolution, fullscreen, aspect) from Steam's userdata, for the debug log.
VideoSettings() {
    try steam := RegRead("HKCU\Software\Valve\Steam", "SteamPath")
    catch
        return "Steam folder not found"
    found := ""
    loop files StrReplace(steam, "/", "\") "\userdata\*", "D" {
        f := A_LoopFileFullPath "\730\local\cfg\cs2_video.txt"
        if !FileExist(f)
            continue
        text := FileRead(f), out := ""
        for k in ["defaultres", "defaultresheight", "fullscreen", "nowindowborder", "aspectratiomode"]
            if RegExMatch(text, '"setting\.' k '"\s+"([^"]*)"', &m)
                out .= k "=" m[1] " "
        found .= A_LoopFileName ": " out "; "
    }
    return found = "" ? "cs2_video.txt not found" : found
}

; Positions are kept relative to the game: x from its centre, y from its top, both in game heights. CS2's interface
; scales with the height and stays centred, so they fit any resolution, 16:9 or 4:3, stretched or not.
Game() {
    WinGetClientPos &x, &y, &w, &h, "ahk_exe cs2.exe"
    return { x: x, y: y, w: w, h: h, k: 1 }
}

; 4:3 stretched on a wider screen: CS2 draws its 1280x960 across the whole window, so x positions spread wider than the
; height says (k). The built-in positions are in CS2's own pixels and need it; learned ones were clicked on this screen.
Stretch(g) {
    res := RenderSize()
    if !res
        return 1
    k := (g.w / g.h) / (res.w / res.h)
    return Abs(k - 1) > 0.02 ? k : 1
}

; CS2's resolution, from the video settings Steam keeps for the connected account.
RenderSize() {
    try steam := RegRead("HKCU\Software\Valve\Steam", "SteamPath")
    catch
        return ""
    account := RegExMatch(Setting("cs2peek", "key"), "^(7656119\d{10})", &m) ? m[1] - 76561197960265728 : 0
    f := StrReplace(steam, "/", "\") "\userdata\" account "\730\local\cfg\cs2_video.txt"
    if !FileExist(f)
        return ""
    text := FileRead(f)
    if RegExMatch(text, '"setting\.defaultres"\s+"(\d+)"', &w) && RegExMatch(text, '"setting\.defaultresheight"\s+"(\d+)"', &h)
        return { w: Integer(w[1]), h: Integer(h[1]) }
    return ""
}

ClickAt(g, fx, fy, button := "Left") {
    x := Round(g.x + g.w / 2 + fx * g.h * g.k), y := Round(g.y + fy * g.h)
    Click x, y, button
    return x "," y
}

; The next left click, relative to the game. Right clicks open the scoreboard's mouse and don't count, except where a
; step takes one (rightOk). Esc stops the learning.
NextClick(g, step, rightOk := false) {
    Say(step)
    KeyWait "LButton"
    KeyWait "RButton"
    loop {
        if stop
            throw Error("stopped")
        for b in (rightOk ? ["LButton", "RButton"] : ["LButton"]) {
            if GetKeyState(b, "P") {
                MouseGetPos &x, &y
                KeyWait b
                SoundBeep 1200, 60
                Trace(step " -> " b " at " x "," y Format(" (relative {:.5f}, {:.5f})", (x - g.x - g.w / 2) / g.h, (y - g.y) / g.h))
                Sleep 400
                Shot("click")
                return { x: (x - g.x - g.w / 2) / g.h, y: (y - g.y) / g.h, right: b = "RButton" }
            }
        }
        Sleep 10
    }
}

Record() {
    global busy := true, stop := false
    ShotsReset()
    g := Game()
    Trace("Learning, CS2 " g.w "x" g.h " at " g.x "," g.y ", screen " A_ScreenWidth "x" A_ScreenHeight)
    try {
        me := NextClick(g, "1/6   Hold Tab, right-click for the mouse, then LEFT-click the NAME of another player`n(not yours: their card is the one to learn)")
        item := NextClick(g, "2/6   LEFT-click  Profile  on their card (the first button)")
        url := NextClick(g, "3/6   LEFT-click the page address at the top of the overlay`n(no address bar? right-click the page instead)", true)
        pick := url.right ? NextClick(g, "3/6   LEFT-click  Copy Page URL") : url
        top := NextClick(g, "4/6   Close the overlay with Shift+Tab, then hold Tab and right-click`nLEFT-click the NAME of player 1 of the TOP team (the first name at the top)")
        fifth := NextClick(g, "5/6   LEFT-click the NAME of player 5 of the TOP team`n(the last name of the top team)")
        bottom := NextClick(g, "6/6   LEFT-click the NAME of player 1 of the BOTTOM team`n(the first name of the bottom team)")
    } catch {
        busy := false
        Trace("Learning stopped")
        return Say("Stopped. F7 to start again.", 4000)
    }
    busy := false
    IniWrite VERSION, INI, "screen", "learnedWith"
    for k, v in Map("x", me.x, "menuX", item.x, "menuY", item.y - me.y, "urlX", url.x, "urlY", url.y, "copyMenu", url.right, "copyX", pick.x, "copyY", pick.y, "top", top.y, "step", (fifth.y - top.y) / 4, "bottom", bottom.y)
        IniWrite Round(v, 5), INI, "screen", k
    SoundBeep 1500, 80
    SoundBeep 1500, 80
    Refresh()
    Say("Done!  Press Esc, then F8 in every warm-up.", 6000)
}

; The Steam profile link of each scoreboard row, in order; "-" for a row without one (a bot, an empty slot).
Profiles() {
    g := Game()
    kx := Stretch(g)
    if Setting("screen", "top") = ""
        g.k := kx
    ; The card's sizes are in CS2's pixels at 960 high (s), and wider when stretched (sx).
    s := g.h / 960, sx := s * kx
    p := Map()
    for k in ["x", "menuX", "menuY", "urlX", "urlY", "copyMenu", "copyX", "copyY", "top", "step", "bottom"]
        p[k] := Float(Setting("screen", k, DEFAULTS[k]))
    wait := Map()
    for k, d in Map("board", 200, "menu", 350, "overlay", 5000, "close", 600)
        wait[k] := Integer(Setting("timing", k, d))
    rows := Integer(Setting("cs2peek", "rows", 5))
    teams := Setting("cs2peek", "teams", "both")
    starts := teams = "top" ? [p["top"]] : teams = "bottom" ? [p["bottom"]] : [p["top"], p["bottom"]]
    Trace("Reading, CS2 " g.w "x" g.h " at " g.x "," g.y ", " (Setting("screen", "top") = "" ? "built-in positions, stretch " Round(g.k, 3) : "learned positions"))
    links := []
    for y0 in starts {
        loop rows {
            if stop {
                Send "{Tab up}"
                throw Error("stopped")
            }
            y := y0 + (A_Index - 1) * p["step"]
            Say("Reading player " links.Length + 1 " of " starts.Length * rows "…   Esc stops")
            Send "{Tab down}"
            Sleep wait["board"]
            ; Always the same spot on the name column, so the card opens centred on it.
            rx := Round(g.x + g.w / 2 + CARD_X * g.h * kx), ry := Round(g.y + y * g.h)
            ; An empty slot (5v2, a player gone): no name, nothing to click.
            Shot("p" links.Length + 1 "-board")
            if !PixelSearch(&nx, &ny, Round(rx - 120 * sx), Round(ry - 7 * s), Round(rx + 40 * sx), Round(ry + 7 * s), 0xFFFFFF, 110) {
                Send "{Tab up}"
                Trace("Player " links.Length + 1 ": empty row at " rx "," ry)
                links.Push("-")
                Sleep wait["board"]
                continue
            }
            Click "Right"
            Sleep wait["board"]
            Click rx, ry
            row := rx "," ry
            Sleep wait["menu"]
            Shot("p" links.Length + 1 "-card")
            b := FindProfile(rx, ry, s, sx)
            if !b {
                Sleep 300
                b := FindProfile(rx, ry, s, sx)
            }
            ; No row of buttons: a bot, or the player's own card (other buttons). Next row.
            if !b {
                Send "{Tab up}"
                Trace("Player " links.Length + 1 ": row " row ", no Profile button on the card")
                links.Push("-")
                Sleep wait["board"]
                continue
            }
            Click b.x, b.y
            entry := b.x "," b.y
            start := A_TickCount
            copied := CopyUrl(g, p, wait["overlay"])
            Shot("p" links.Length + 1 "-after")
            Send "{Tab up}"
            Trace("Player " links.Length + 1 ": row " row ", menu " entry ", copied " (copied = "" ? "nothing" : SubStr(copied, 1, 80)) " after " A_TickCount - start " ms")
            ; No profile came up: no overlay to close either.
            if !RegExMatch(copied, "steamcommunity\.com/(?:id|profiles)/[\w-]+", &m) {
                links.Push("-")
                continue
            }
            links.Push("https://" m[0])
            ; Each Profile opens a new tab in the overlay's browser: this one is done.
            Send "^w"
            Sleep 150
            Send "+{Tab}"
            Sleep wait["close"]
        }
    }
    return links
}

; The Steam overlay opens in half a second or in two, depending on the PC and the page: the macro tries to copy the
; profile's address until it works, up to `limit` ms, and moves on as soon as it has it.
CopyUrl(g, p, limit) {
    end := A_TickCount + limit
    Sleep 400
    loop {
        A_Clipboard := ""
        if p["copyMenu"] {
            ClickAt(g, p["urlX"], p["urlY"], "Right")
            Sleep 300
            ClickAt(g, p["copyX"], p["copyY"])
        } else {
            ClickAt(g, p["urlX"], p["urlY"])
            Sleep 80
            Send "^a^c"
        }
        if ClipWait(0.4) && RegExMatch(A_Clipboard, "steamcommunity\.com/(?:id|profiles)/[\w-]+")
            return A_Clipboard
        if stop || A_TickCount > end
            return ""
        ; A right-click outside the overlay would toggle the scoreboard's mouse: that way waits longer between tries.
        Sleep p["copyMenu"] ? 1200 : 200
    }
}

; The card's Profile button: the first of its row of white icons (Profile, Message, Send, …, Report, 71 and 257 px
; apart). The card opens just right of the cursor (Profile about 60 px right of the click, in the debug sessions) and its
; row of buttons sits lower on the cards of players with a Premier rating, so it is searched below the click.
FindProfile(cx, cy, s, sx) {
    x := cx + 60 * sx, y := cy + 25 * s, bottom := cy + 240 * s
    while y < bottom {
        if !PixelSearch(&fx, &fy, Round(x - 8 * sx), Round(y), Round(x + 8 * sx), Round(bottom), 0xFFFFFF, 40)
            return ""
        if WhiteNear(fx + 71 * sx, fy, s) && WhiteNear(fx + 257 * sx, fy, s)
            return { x: Round(fx + 4 * sx), y: Round(fy + 8 * s) }
        y := fy + 1
    }
    return ""
}

WhiteNear(x, y, s) => PixelSearch(&px, &py, Round(x - 12 * s), Round(y - 10 * s), Round(x + 12 * s), Round(y + 10 * s), 0xFFFFFF, 40)

Json(s) {
    out := ""
    loop StrLen(s) {
        c := NumGet(StrPtr(s), (A_Index - 1) * 2, "UShort")
        out .= c = 34 ? '\"' : c = 92 ? "\\" : c < 32 || c > 126 ? Format("\u{:04x}", c) : Chr(c)
    }
    return '"' out '"'
}

Lobby() {
    key := Setting("cs2peek", "key")
    if !RegExMatch(key, KEY_RE)
        return Say("Connect your account first: open CS2Peek Macro, next to the clock.", 6000)
    if FileExist(LOGFILE) && FileGetSize(LOGFILE) > 300000
        FileDelete LOGFILE
    global busy := true, stop := false
    ShotsReset()
    try links := Profiles()
    catch {
        busy := false
        Trace("Reading stopped")
        return Say("Stopped.", 3000)
    }
    busy := false
    list := "", got := 0
    for l in links {
        list .= (A_Index > 1 ? "," : "") Json(l)
        got += l != "-"
    }
    if !got
        return Say("No profile came up. F7 to show me your scoreboard again.", 8000)
    Say("Sending…")
    try {
        req := Http("POST", SITE "/api/lobby/scan", '{"key":' Json(key) ',"links":[' list ']}')
        body := req.ResponseText
    } catch as e {
        Trace("Send failed: " e.Message)
        return Say("cs2peek.com didn't answer. Press F8 again.", 6000)
    }
    Trace("Sent " got " profiles, answer " req.Status ": " SubStr(body, 1, 200))
    if RegExMatch(body, '"found":(\d+),"total":(\d+)', &m)
        result := m[1] "/" m[2] " players in your lobby. The game plan is coming in your Steam chat."
    else
        result := RegExMatch(body, '"error":"([^"]+)"', &err) ? err[1] : "cs2peek.com answered " req.Status "."
    lastRun.Text := "Last time: " result
    Say(result, 8000)
}
