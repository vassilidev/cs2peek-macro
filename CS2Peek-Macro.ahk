; CS2Peek Macro: press F8 in a CS2 warm-up and your lobby goes to cs2peek.com/live. It opens each scoreboard row's Steam
; profile, so every player is the right account and the teams are exact; the CS2Peek bot then sends the game plan to
; your Steam chat. Clicks and key presses only: it never reads or changes the game's memory or files, and it only talks
; to cs2peek.com.
#Requires AutoHotkey v2.0
#SingleInstance Force
; Warnings to the console, never as a dialog (the build checks the script with no one to click).
#Warn All, StdOut
; Windows' own text recognition (Descolada's OCR library, MIT): finds the scoreboard's names and the card's Profile word.
#Include Lib\OCR.ahk
;@Ahk2Exe-SetName CS2Peek Macro
;@Ahk2Exe-SetDescription CS2Peek Macro
;@Ahk2Exe-SetCopyright MIT License
;@Ahk2Exe-SetVersion 1.11.0
;@Ahk2Exe-SetMainIcon cs2peek.ico

VERSION := "1.11.0"
SITE := "https://cs2peek.com"
KEY_RE := "^7656119\d{10}\.[\w-]{22}$"
DirCreate A_AppData "\CS2Peek"
INI := A_AppData "\CS2Peek\macro.ini"
LOGFILE := A_AppData "\CS2Peek\debug.log"
; A screenshot at each step of the last run, learning or click recording: Debug, shots.
SHOTS := A_AppData "\CS2Peek\shots"
shotCount := 0
STARTUP := A_Startup "\CS2Peek Macro.lnk"
; CS2's scoreboard and the Steam overlay, measured on real screenshots (1280x960), relative to the game: x from its
; centre and y from its top, in game heights. Rows are read by OCR; these are the fallback when nothing is read.
; CARD_X: where rows are clicked, on the name column (the card opens just right of it); NAMES_X: where names start.
CARD_X := -0.10417, NAMES_X := -0.23021
DEFAULTS := Map("x", -0.17708, "menuX", -0.31146, "menuY", 0.06875, "urlX", 0.0625, "urlY", 0.11042, "copyMenu", 0, "copyX", 0.0625, "copyY", 0.11042, "top", 0.38229, "step", 0.02396, "bottom", 0.60625)
; busy: learning or reading the scoreboard, when Esc stops it.
busy := false, stop := false, recording := false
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
A_TrayMenu.Add("Record my clicks (debug)", (*) => StartRecording())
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
footer := win.Add("Link", "xm y+16", '<a href="https://cs2peek.com/live">Your lobby</a>     <a href="https://github.com/vassilidev/cs2peek-macro">How it works</a>     <a id="update">Check for updates</a>     Debug: <a id="record">record my clicks</a> · <a id="log">log</a> · <a id="shots">shots</a>')
footer.OnEvent("Click", (ctrl, id, href) => id = "log" ? OpenLog() : id = "update" ? Update(true) : id = "record" ? StartRecording() : id = "shots" ? OpenShots() : Run(href))
updateInfo := win.Add("Text", "xm y+6 w420 c999999", "v" VERSION)
win.OnEvent("Close", (*) => (win.Hide(), TrayTip("Still here, next to the clock. F8 in a CS2 warm-up.", "CS2Peek Macro")))

; In game: one line near the bottom of the screen that clicks go through.
banner := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20")
banner.BackColor := "10151D"
banner.MarginX := 14, banner.MarginY := 6
banner.SetFont("s11 bold cE9A23B", "Segoe UI")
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
#HotIf recording && WinActive("ahk_exe cs2.exe")
~LButton::RecordClick("left")
~RButton::RecordClick("right")
F9::StopRecording()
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
Shot(name, cx := "", cy := "") {
    static token := 0
    global shotCount
    if !token {
        DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
        si := Buffer(24, 0)
        NumPut("UInt", 1, si)
        DllCall("gdiplus\GdiplusStartup", "Ptr*", &token, "Ptr", si, "Ptr", 0)
    }
    shotCount += 1
    fname := Format("{:03}", shotCount) "-" name
    w := A_ScreenWidth, h := A_ScreenHeight
    sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
    hbm := DllCall("CreateCompatibleBitmap", "Ptr", sdc, "Int", w, "Int", h, "Ptr")
    old := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
    DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", 0, "Int", 0, "UInt", 0x40CC0020)
    ; A red ring where the click was.
    if cx != "" {
        pen := DllCall("CreatePen", "Int", 0, "Int", 3, "UInt", 0x0000FF, "Ptr")
        oldPen := DllCall("SelectObject", "Ptr", mdc, "Ptr", pen, "Ptr")
        oldBrush := DllCall("SelectObject", "Ptr", mdc, "Ptr", DllCall("GetStockObject", "Int", 5, "Ptr"), "Ptr")
        DllCall("Ellipse", "Ptr", mdc, "Int", cx - 14, "Int", cy - 14, "Int", cx + 14, "Int", cy + 14)
        DllCall("SelectObject", "Ptr", mdc, "Ptr", oldPen)
        DllCall("SelectObject", "Ptr", mdc, "Ptr", oldBrush)
        DllCall("DeleteObject", "Ptr", pen)
    }
    DllCall("SelectObject", "Ptr", mdc, "Ptr", old)
    bmp := 0
    made := DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "Ptr", hbm, "Ptr", 0, "Ptr*", &bmp)
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "Str", "{557CF401-1A04-11D3-9A73-0000F81EF32E}", "Ptr", clsid)
    saved := bmp ? DllCall("gdiplus\GdipSaveImageToFile", "Ptr", bmp, "Str", SHOTS "\" fname ".jpg", "Ptr", clsid, "Ptr", 0) : -1
    if bmp
        DllCall("gdiplus\GdipDisposeImage", "Ptr", bmp)
    ext := ".jpg"
    ; No JPEG (GDI+ refused): the raw bitmap, bigger but always there.
    if !FileExist(SHOTS "\" fname ".jpg") {
        SaveBmp(sdc, hbm, w, h, SHOTS "\" fname ".bmp")
        ext := ".bmp (jpeg failed: start " token ", bitmap " made ", save " saved ")"
    }
    DllCall("DeleteObject", "Ptr", hbm)
    DllCall("DeleteDC", "Ptr", mdc)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    Trace("    shot " fname ext)
}

; A 24-bit BMP of a bitmap, written by hand: no GDI+ needed.
SaveBmp(dc, hbm, w, h, path) {
    info := Buffer(40, 0)
    NumPut("UInt", 40, info, 0), NumPut("Int", w, info, 4), NumPut("Int", -h, info, 8)
    NumPut("UShort", 1, info, 12), NumPut("UShort", 24, info, 14)
    size := ((w * 3 + 3) & ~3) * h
    bits := Buffer(size)
    DllCall("GetDIBits", "Ptr", dc, "Ptr", hbm, "UInt", 0, "UInt", h, "Ptr", bits, "Ptr", info, "UInt", 0)
    f := FileOpen(path, "w")
    f.WriteUShort(0x4D42), f.WriteUInt(54 + size), f.WriteUInt(0), f.WriteUInt(54)
    f.RawWrite(info, 40)
    f.RawWrite(bits, size)
    f.Close()
}

OpenLog() {
    if !FileExist(LOGFILE)
        FileAppend "CS2Peek Macro " VERSION ": nothing logged yet.`n", LOGFILE, "UTF-8"
    Run LOGFILE
}

; As small as its text (the learning steps take two lines), low on the screen, under the player cards.
Say(text, ms := 0) {
    lines := StrSplit(text, "`n").Length
    bannerText.Value := text
    bannerText.Move(, , lines > 1 ? 980 : 640, lines * 21)
    banner.Show("NoActivate xCenter y" (A_ScreenHeight - 50 - lines * 21) " AutoSize")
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

; Debug: every click in CS2 is logged and followed by a screenshot with a red ring where it was, until F9. The player
; does it by hand once, the log and the shots show where everything really is.
StartRecording() {
    if MsgBox("In CS2, do it by hand: open the scoreboard, click a player, Profile, the overlay's address, close it, the next player… Every click is logged with a screenshot. F9 stops.`n`nThen send Debug: log and the shots.", "Record my clicks", "OKCancel Iconi") != "OK"
        return
    ShotsReset()
    global recording := true
    Trace("=== Recording clicks, macro " VERSION)
    try {
        g := Game()
        Trace("Windows " A_ScreenWidth "x" A_ScreenHeight " at " A_ScreenDPI " dpi, CS2 client " g.w "x" g.h " at " g.x "," g.y)
    }
    Trace("CS2 video: " VideoSettings())
    win.Hide()
    TrayTip "Recording your clicks in CS2. F9 stops.", "CS2Peek Macro"
}

RecordClick(button) {
    MouseGetPos &x, &y
    Trace("Click " button " at " x "," y)
    SetTimer () => Shot("click-" button, x, y), -450
}

StopRecording() {
    global recording := false
    Trace("=== Recording stopped")
    Say("Recording stopped. Send Debug: log and the shots.", 6000)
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
                Shot("click", x, y)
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

; The Steam profile link of each enemy, then "|" and the player's own (their teammates aren't opened, the enemies are
; what counts and it's twice as fast); every player, top team first, when their own row or the line between the teams
; isn't found. "-" for a player whose profile didn't come through (a bot, a card without Profile).
Profiles() {
    g := Game()
    kx := Stretch(g)
    if Setting("screen", "top") = ""
        g.k := kx
    ; CS2's sizes are in its pixels at 960 high (s), and wider when stretched (sx).
    s := g.h / 960, sx := s * kx
    p := Map()
    for k in ["x", "menuX", "menuY", "urlX", "urlY", "copyMenu", "copyX", "copyY", "top", "step", "bottom"]
        p[k] := Float(Setting("screen", k, DEFAULTS[k]))
    wait := Map()
    for k, d in Map("board", 200, "menu", 350, "overlay", 5000, "close", 350)
        wait[k] := Integer(Setting("timing", k, d))
    Trace("Reading, CS2 " g.w "x" g.h " at " g.x "," g.y ", stretch " Round(kx, 3))
    rows := ReadRows(g, p, s, sx, kx, wait, &mine)
    rows := EnemyRows(rows, mine)
    total := 0
    for r in rows
        total += r != "|"
    rx := Round(g.x + g.w / 2 + CARD_X * g.h * kx)
    links := [], n := 0
    for ry in rows {
        if ry = "|" {
            links.Push("|")
            continue
        }
        if stop {
            HoldTab(false)
            throw Error("stopped")
        }
        n++
        if ry = mine {
            links.Push("https://steamcommunity.com/profiles/" SubStr(Setting("cs2peek", "key"), 1, 17))
            Trace("Player " n ": row " rx "," ry ", you")
            continue
        }
        Say("Reading player " n " of " total "…   Esc stops")
        HoldTab(true)
        Sleep wait["board"]
        Click "Right"
        Sleep wait["board"]
        Click rx, ry
        Sleep wait["menu"]
        b := OcrProfile(rx, ry, s, sx, n)
        if !b {
            Sleep 250
            b := OcrProfile(rx, ry, s, sx, n, true)
        }
        ; No Profile on the card (a bot, or the card didn't open): next player.
        if !b {
            Shot("p" n "-card", rx, ry)
            ; A card left open would catch the next click: a click on the scoreboard's empty bottom closes it.
            Click Round(g.x + g.w / 2), Round(g.y + 0.75 * g.h)
            Sleep 150
            HoldTab(false)
            Trace("Player " n ": row " rx "," ry ", no Profile on the card")
            links.Push("-")
            Sleep wait["board"]
            continue
        }
        Click b.x, b.y
        ; The overlay opens on its own from here: Tab would only move its focus.
        HoldTab(false)
        start := A_TickCount
        copied := CopyUrl(g, p, wait["overlay"])
        if !RegExMatch(copied, "steamcommunity")
            Shot("p" n "-after", b.x, b.y)
        Trace("Player " n ": row " rx "," ry ", Profile " b.x "," b.y ", copied " (copied = "" ? "nothing" : SubStr(copied, 1, 80)) " after " A_TickCount - start " ms")
        ; No overlay came up: nothing to close (Ctrl+W or Shift+Tab would reach the game).
        if copied = "" {
            links.Push("-")
            continue
        }
        links.Push(RegExMatch(copied, "steamcommunity\.com/(?:id|profiles)/[\w-]+", &m) ? "https://" m[0] : "-")
        ; Each Profile opens a new tab in the overlay's browser: this one is done.
        Send "^w"
        Sleep 150
        Send "+{Tab}"
        Sleep wait["close"]
    }
    HoldTab(false)
    return links
}

; The enemy team's rows, then "|" and the player's own row. All the rows when it can't tell which team is theirs.
EnemyRows(rows, mine) {
    bar := 0
    for r in rows
        if r = "|"
            bar := A_Index
    if !mine || !bar {
        Trace("  your team isn't known: every row is read")
        return rows
    }
    upper := [], lower := [], mineUp := false
    for r in rows
        if A_Index < bar
            upper.Push(r), mineUp := mineUp || r = mine
        else if A_Index > bar
            lower.Push(r)
    enemy := mineUp ? lower : upper
    Trace("  " enemy.Length " enemies, " (mineUp ? "bottom" : "top") " team; yours is skipped")
    enemy.Push("|", mine)
    return enemy
}

; The players' rows (screen y), so any team sizes work (1v1, 5v4, 9v9): each row is a band lighter than the panel beside
; it (a dead player's row isn't, but its cross is), plus the names OCR reads, plus the rows between two of those on the
; 23 px grid. "|" at the biggest gap, between the teams. The built-in or learned rows when nothing is found.
ReadRows(g, p, s, sx, kx, wait, &mine) {
    X(fx) => Round(g.x + g.w / 2 + fx * g.h * kx)
    HoldTab(true)
    Sleep wait["board"] + 150
    Shot("board")
    y1 := Round(g.y + 0.34 * g.h), y2 := Round(g.y + 0.80 * g.h)
    bands := RowBands(X(-0.3535), y1, Round(36 * sx), y2 - y1, s, sx)
    names := []
    try {
        x1 := X(NAMES_X - 0.02)
        res := OCR.FromRect(x1, y1, X(0.0625) - x1, y2 - y1, { scale: 2 })
        for line in res.Lines
            if Abs(line.x - X(NAMES_X)) <= 22 * sx && line.w >= 14 * sx && line.h <= 24 * s
                names.Push({ y: Round(line.y + line.h / 2), text: line.Text })
    } catch as e {
        Trace("OCR failed: " e.Message)
    }
    mine := 0
    list := ""
    for y in bands
        list .= y "`n"
    for nm in names
        list .= nm.y "`n"
    ys := []
    if list != ""
        for y in StrSplit(Sort(RTrim(list, "`n"), "N"), "`n")
            if !ys.Length || y - ys[ys.Length] > 8 * s
                ys.Push(Integer(y))
            else
                ys[ys.Length] := Max(ys[ys.Length], Integer(y))
    if !ys.Length {
        Trace("  no rows found: built-in or learned rows")
        rows := []
        for y0 in [p["top"], p["bottom"]] {
            if A_Index = 2
                rows.Push("|")
            loop 5
                rows.Push(Round(g.y + (y0 + (A_Index - 1) * p["step"]) * g.h))
        }
        return rows
    }
    ; Rows missed between two found ones, on the grid.
    pitch := 23 * s, full := [ys[1]]
    loop ys.Length - 1 {
        gap := ys[A_Index + 1] - ys[A_Index], k := Round(gap / pitch)
        if k >= 2 && k <= 4 && Abs(gap - k * pitch) < 5 * s
            loop k - 1
                full.Push(Round(ys[A_Index] + A_Index * gap / k))
        full.Push(ys[A_Index + 1])
    }
    ys := full
    ; Tab stays down: the first player's card opens on this same scoreboard.
    mine := MyRow(X(-0.083), Round(80 * sx), ys, s)
    for y in ys {
        label := "?"
        for nm in names
            if Abs(nm.y - y) <= 9 * s
                label := nm.text
        Trace("  row " y ": " label)
    }
    ; The teams are apart by much more than two rows.
    cut := 0, widest := 0
    loop ys.Length - 1 {
        gap := ys[A_Index + 1] - ys[A_Index]
        if gap > widest
            widest := gap, cut := A_Index
    }
    rows := []
    for y in ys {
        rows.Push(y)
        if A_Index = cut && widest > 50 * s
            rows.Push("|")
    }
    return rows
}

; The centres of the scoreboard's row bands: a strip from the panel just left of the rows (its first 9 px) into the rows'
; left end (from 15 px). The scoreboard is see-through, so a row is told by being lighter than the panel beside it, whatever
; is behind.
RowBands(x, y, w, h, s, sx) {
    bits := Grab(x, y, w, h)
    Lum(row, c1, c2) {
        sum := 0
        loop c2 - c1 {
            o := row + (c1 + A_Index - 1) * 4
            sum += NumGet(bits, o, "UChar") + NumGet(bits, o + 1, "UChar") + NumGet(bits, o + 2, "UChar")
        }
        return sum / (3 * (c2 - c1))
    }
    panel := Round(9 * sx), first := Round(15 * sx)
    ys := [], start := 0
    loop h + 1 {
        lit := A_Index <= h && Lum((A_Index - 1) * w * 4, first, w) - Lum((A_Index - 1) * w * 4, 0, panel) > 5
        if lit && !start
            start := A_Index
        else if !lit && start {
            if A_Index - start >= 8 * s && A_Index - start <= 30 * s
                ys.Push(y + Round((start + A_Index - 1) / 2) - 1)
            start := 0
        }
    }
    Trace("  " ys.Length " row bands")
    return ys
}

; The player's own row is tinted (blue for CT, gold for T), the others grey: the most coloured row, if clearly so. Its
; card has other buttons and its profile is known from the key, so it isn't opened. 0 when none stands out.
MyRow(x, w, ys, s) {
    if ys.Length < 2
        return 0
    top := ys[1] - Round(6 * s), bits := Grab(x, top, w, ys[ys.Length] - top + 1)
    sats := []
    for y in ys {
        r := 0, gr := 0, b := 0, o := (y - Round(6 * s) - top) * w * 4
        loop w {
            b += NumGet(bits, o, "UChar"), gr += NumGet(bits, o + 1, "UChar"), r += NumGet(bits, o + 2, "UChar"), o += 4
        }
        sats.Push((Max(r, gr, b) - Min(r, gr, b)) / w)
    }
    best := 1, second := 0
    for v in sats
        if v > sats[best]
            best := A_Index
    for v in sats
        if A_Index != best && v > second
            second := v
    ; A dead player's row is dimmer: tint 22 against 12 for the next one, 42 against 13 alive.
    found := sats[best] > 17 && sats[best] - second > 7
    Trace("  own row: " (found ? ys[best] : "none") Format(" (tint {:.0f}, next {:.0f})", sats[best], second))
    return found ? ys[best] : 0
}

; A part of the screen as 32-bit pixels, top row first (blue, green, red, unused).
Grab(x, y, w, h) {
    sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
    hbm := DllCall("CreateCompatibleBitmap", "Ptr", sdc, "Int", w, "Int", h, "Ptr")
    old := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
    DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", x, "Int", y, "UInt", 0x40CC0020)
    DllCall("SelectObject", "Ptr", mdc, "Ptr", old)
    info := Buffer(40, 0)
    NumPut("UInt", 40, info, 0), NumPut("Int", w, info, 4), NumPut("Int", -h, info, 8)
    NumPut("UShort", 1, info, 12), NumPut("UShort", 32, info, 14)
    bits := Buffer(w * h * 4)
    DllCall("GetDIBits", "Ptr", sdc, "Ptr", hbm, "UInt", 0, "UInt", h, "Ptr", bits, "Ptr", info, "UInt", 0)
    DllCall("DeleteObject", "Ptr", hbm)
    DllCall("DeleteDC", "Ptr", mdc)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
    return bits
}

; Tab held like a finger does: the key repeats while it's down, and CS2 keeps the scoreboard open on that.
HoldTab(on) {
    SetTimer TabRepeat, on ? 100 : 0
    Send on ? "{Tab down}" : "{Tab up}"
}

TabRepeat() => Send("{Tab down}")

; The card's Profile button. The card always opens at the same x for a click on the name column (Profile 68 px right of
; it), only its height changes (lower on cards with a Premier rating), so any word of the action row gives Profile's y:
; OCR rarely reads "Profile" but mostly Message ("M e•age"), Send or Report ("Repaat"); Commend and Copy Crosshair sit
; 65 and 60 px lower (their x moves with a Kick button, not their y).
OcrProfile(cx, cy, s, sx, n := 0, wide := false) {
    ; Only the strip of Profile, Message and Send: OCR time grows with the area. OCR sometimes drops a card's buttons, so
    ; the second try reads the whole card at another scale, which reads them differently.
    x1 := Round(cx + (wide ? 0 : 40) * sx), y1 := Max(0, Round(cy - 260 * s))
    w := Min(Round((wide ? 420 : 200) * sx), A_ScreenWidth - x1), h := Min(Round(540 * s), A_ScreenHeight - y1)
    try res := OCR.FromRect(x1, y1, w, h, { scale: wide ? 2 : 3 })
    catch as e {
        Trace("OCR failed: " e.Message)
        return ""
    }
    Trace("  card " n " reads: " SubStr(RegExReplace(res.Text, "\s+", " "), 1, 200))
    px := Round(cx + 68 * sx)
    ; [word, distance above Profile]; an array, a Map would sort them.
    for i, pair in [["i)^pr[o0]f", 0], ["i)^send$|^envo", 0], ["i)ssage|e\S?age$", 0], ["i)^rep[a-z]{2,4}$|^signal", 0], ["i)^c[o0]mmend|^recomm", 65], ["i)^c[oa0]py$", 60]] {
        for word in res.Words {
            ; Words left of the card are the scoreboard's.
            if word.x > cx + 30 * sx && (i > 1 || word.x < cx + 120 * sx) && RegExMatch(word.Text, pair[1]) {
                Trace("  card " n ": Profile placed from " word.Text " at " Round(word.x) "," Round(word.y))
                return { x: i = 1 ? Round(word.x + word.w / 2) : px, y: Round(word.y + word.h / 2 - pair[2] * s) }
            }
        }
    }
    return ""
}

; The Steam overlay opens in half a second or in two, depending on the PC and the page. Its address bar is read until it
; shows steamcommunity, and only then copied: Ctrl in the game (no overlay) opens the map overview when dead.
CopyUrl(g, p, limit) {
    end := A_TickCount + limit
    x1 := Round(g.x + 0.15 * g.w), y1 := Round(g.y + 0.07 * g.h)
    loop {
        Sleep 250
        try seen := OCR.FromRect(x1, y1, Round(0.82 * g.w), Round(0.06 * g.h), { scale: 2 }).Text
        catch
            seen := ""
        if RegExMatch(seen, "i)steam|commun|\d{8}")
            break
        if stop || A_TickCount > end {
            Trace("  no overlay, its bar reads: " SubStr(seen, 1, 80))
            Shot("no-overlay")
            return ""
        }
    }
    ; Clicked while the page still loads, the bar can lose focus and Ctrl+A select the page: its text starts with the
    ; address too, so that's taken as well. Copied too soon, the page's loading empties it: one wait beats a retry.
    Sleep 400
    loop 5 {
        A_Clipboard := ""
        if p["copyMenu"] {
            ClickAt(g, p["urlX"], p["urlY"], "Right")
            Sleep 300
            ClickAt(g, p["copyX"], p["copyY"])
        } else {
            ClickAt(g, p["urlX"], p["urlY"])
            Sleep 120
            Send "^a^c"
        }
        if ClipWait(0.4) && RegExMatch(A_Clipboard, "https?://steamcommunity\.com/(?:id|profiles)/[\w-]+", &m)
            return m[0]
        if stop
            break
        Sleep 250
    }
    Trace("  address not copied, clipboard: " SubStr(A_Clipboard, 1, 80))
    return "overlay"
}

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
        HoldTab(false)
        busy := false
        Trace("Reading stopped")
        return Say("Stopped.", 3000)
    }
    busy := false
    list := "", got := 0
    for l in links {
        list .= (A_Index > 1 ? "," : "") Json(l)
        got += l != "-" && l != "|"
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
        result := m[1] "/" m[2] " players sent: game plan in your Steam chat"
    else
        result := RegExMatch(body, '"error":"([^"]+)"', &err) ? err[1] : "cs2peek.com answered " req.Status "."
    lastRun.Text := "Last time: " result
    Say(result, 3500)
}
