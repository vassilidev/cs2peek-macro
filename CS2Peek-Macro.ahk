; CS2Peek Macro: press F8 in a CS2 warm-up and your lobby goes to cs2peek.com/live. It opens each scoreboard row's Steam
; profile, so every player is the right account and the teams are exact; the CS2Peek bot then sends the game plan to
; your Steam chat. Clicks and key presses only: it never reads or changes the game's memory or files, and it only talks
; to cs2peek.com.
#Requires AutoHotkey v2.0
#SingleInstance Force
;@Ahk2Exe-SetName CS2Peek Macro
;@Ahk2Exe-SetDescription CS2Peek Macro
;@Ahk2Exe-SetCopyright MIT License
;@Ahk2Exe-SetVersion 1.1.0
;@Ahk2Exe-SetMainIcon cs2peek.ico

VERSION := "1.1.0"
SITE := "https://cs2peek.com"
KEY_RE := "^7656119\d{10}\.[\w-]{22}$"
DirCreate A_AppData "\CS2Peek"
INI := A_AppData "\CS2Peek\macro.ini"

CoordMode "Mouse", "Screen"
SendMode "Event"
; Games miss inputs sent faster than a frame.
SetKeyDelay 20, 20
SetMouseDelay 20

if !A_IsCompiled && FileExist(A_ScriptDir "\cs2peek.ico")
    TraySetIcon A_ScriptDir "\cs2peek.ico"
A_IconTip := "CS2Peek Macro: press F8 in a CS2 warm-up"
A_TrayMenu.Delete()
A_TrayMenu.Add("Open CS2Peek Macro", (*) => win.Show())
A_TrayMenu.Add("Quit", (*) => ExitApp())
A_TrayMenu.Default := "Open CS2Peek Macro"
A_TrayMenu.ClickCount := 1

; The window: two steps with a check mark when done, then F8.
win := Gui("-MaximizeBox", "CS2Peek Macro")
win.MarginX := 22, win.MarginY := 18
win.SetFont("s16 bold", "Segoe UI")
win.Add("Text", , "CS2Peek Macro")
win.SetFont("s10 norm")
win.Add("Text", "w400 c666666", "Press F8 in a CS2 warm-up: your whole lobby on cs2peek.com, every player on the right account, and the game plan in your Steam chat.")
accountTitle := Step(&accountBtn, &accountInfo, (*) => Connect())
screenTitle := Step(&screenBtn, &screenInfo, (*) => Learn())
win.SetFont("s11 bold")
win.Add("Text", "xm y+16 w400", "3.  In a CS2 warm-up, press F8")
win.SetFont("s10 norm")
lastRun := win.Add("Text", "xm w400 c666666", "About a second per player.")
win.Add("Link", "xm y+18", '<a href="https://cs2peek.com/live">Your lobby</a>     <a href="https://github.com/vassilidev/cs2peek-macro">How it works</a>')
win.OnEvent("Close", (*) => (win.Hide(), TrayTip("Still here, next to the clock. Press F8 in a CS2 warm-up.", "CS2Peek Macro")))

; In game: one line near the bottom of the screen that clicks go through.
banner := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20")
banner.BackColor := "10151D"
banner.MarginX := 18, banner.MarginY := 10
banner.SetFont("s13 bold cE9A23B", "Segoe UI")
bannerText := banner.Add("Text", "w760 Center")

Refresh()
win.Show()

#HotIf WinActive("ahk_exe cs2.exe")
F8::Lobby()
#HotIf

Step(&btn, &info, onClick) {
    win.SetFont("s11 bold")
    title := win.Add("Text", "xm y+16 w240")
    win.SetFont("s10 norm")
    btn := win.Add("Button", "x+10 yp-3 w150 h30")
    btn.OnEvent("Click", onClick)
    info := win.Add("Text", "xm w400 c666666")
    return title
}

Refresh() {
    linked := RegExMatch(Setting("cs2peek", "key"), KEY_RE)
    accountTitle.Text := (linked ? "✓  " : "1.  ") "Your CS2Peek account"
    accountBtn.Text := linked ? "Reconnect" : "Connect with Steam"
    accountInfo.Text := linked ? "Connected." : "Opens your browser to sign in through Steam, once."
    learned := Setting("screen", "top") != ""
    screenTitle.Text := (learned ? "✓  " : "2.  ") "Your scoreboard"
    screenBtn.Text := learned ? "Show it again" : "Show me"
    screenInfo.Text := learned ? "Learned. Show it again if you change resolution or a profile is missed." : "Six clicks in CS2, once, in any match (even practice with bots)."
}

Setting(section, k, default := "") => IniRead(INI, section, k, default)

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
    Refresh()
    win.Show()
}

Learn() {
    steps := "
    (
In CS2, in any match (even Play → Practice with bots), you'll click six things. Each click beeps; two beeps when it's done. Esc stops.

1.  Hold Tab and right-click to get the cursor, then click your own name.
2.  Click “Steam profile” in the menu: the Steam overlay opens.
3.  Click the page address at the top of the overlay.
     No address bar? Right-click the page, then click “Copy Page URL”.
4.  Close the overlay (Shift+Tab). Hold Tab, right-click, click the 1st player of the top team.
5.  Click the 2nd player of the top team.
6.  Click the 1st player of the bottom team.

Click OK, then go to CS2: the steps show at the bottom of the screen.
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

; Positions are kept relative to the game: x from its centre, y from its top, both in game heights. CS2's interface
; scales with the height and stays centred, so they fit any resolution, 16:9 or 4:3, stretched or not.
Game() {
    WinGetClientPos &x, &y, &w, &h, "ahk_exe cs2.exe"
    return { x: x, y: y, w: w, h: h }
}

ClickAt(g, fx, fy, button := "Left") => Click(Round(g.x + g.w / 2 + fx * g.h), Round(g.y + fy * g.h), button)

; The next left or right click, relative to the game; Esc stops the learning.
NextClick(g, step) {
    Say(step)
    loop {
        if GetKeyState("Esc", "P")
            throw Error("stopped")
        for b in ["LButton", "RButton"] {
            if GetKeyState(b, "P") {
                MouseGetPos &x, &y
                KeyWait b
                SoundBeep 1200, 60
                return { x: (x - g.x - g.w / 2) / g.h, y: (y - g.y) / g.h, right: b = "RButton" }
            }
        }
        Sleep 10
    }
}

Record() {
    g := Game()
    try {
        me := NextClick(g, "1/6   Hold Tab, right-click for the cursor, then click YOUR name")
        item := NextClick(g, "2/6   Click  Steam profile  in the menu")
        url := NextClick(g, "3/6   Click the page address at the top of the overlay   (none? right-click the page)")
        pick := url.right ? NextClick(g, "3/6   Click  Copy Page URL") : url
        top := NextClick(g, "4/6   Close the overlay (Shift+Tab), hold Tab, right-click, click the 1st player of the TOP team")
        second := NextClick(g, "5/6   Click the 2nd player of the TOP team")
        bottom := NextClick(g, "6/6   Click the 1st player of the BOTTOM team")
    } catch {
        return Say("Stopped. Start again from the CS2Peek Macro window.", 4000)
    }
    for k, v in Map("x", me.x, "menuX", item.x, "menuY", item.y - me.y, "urlX", url.x, "urlY", url.y, "copyMenu", url.right, "copyX", pick.x, "copyY", pick.y, "top", top.y, "step", second.y - top.y, "bottom", bottom.y)
        IniWrite Round(v, 5), INI, "screen", k
    SoundBeep 1500, 80
    SoundBeep 1500, 80
    Refresh()
    Say("Done!  Press Esc, then F8 in every warm-up.", 6000)
}

; The Steam profile link of each scoreboard row, in order; "-" for a row without one (a bot, an empty slot).
Profiles() {
    g := Game()
    p := Map()
    for k in ["x", "menuX", "menuY", "urlX", "urlY", "copyMenu", "copyX", "copyY", "top", "step", "bottom"]
        p[k] := Float(Setting("screen", k, 0))
    wait := Map()
    for k, d in Map("board", 100, "menu", 150, "overlay", 600, "close", 200)
        wait[k] := Integer(Setting("timing", k, d))
    rows := Integer(Setting("cs2peek", "rows", 5))
    teams := Setting("cs2peek", "teams", "both")
    starts := teams = "top" ? [p["top"]] : teams = "bottom" ? [p["bottom"]] : [p["top"], p["bottom"]]
    links := []
    for y0 in starts {
        loop rows {
            y := y0 + (A_Index - 1) * p["step"]
            Say("Reading player " links.Length + 1 " of " starts.Length * rows "…")
            Send "{Tab down}"
            Sleep wait["board"]
            Click "Right"
            Sleep wait["board"]
            ClickAt(g, p["x"], y)
            Sleep wait["menu"]
            ClickAt(g, p["menuX"], y + p["menuY"])
            Sleep wait["overlay"]
            A_Clipboard := ""
            if p["copyMenu"] {
                ClickAt(g, p["urlX"], p["urlY"], "Right")
                Sleep wait["menu"]
                ClickAt(g, p["copyX"], p["copyY"])
            } else {
                ClickAt(g, p["urlX"], p["urlY"])
                Send "^a^c"
            }
            Send "{Tab up}"
            ; No profile came up: no overlay to close either.
            if !ClipWait(1) || !RegExMatch(A_Clipboard, "steamcommunity\.com/(?:id|profiles)/[\w-]+", &m) {
                links.Push("-")
                continue
            }
            links.Push("https://" m[0])
            Send "+{Tab}"
            Sleep wait["close"]
        }
    }
    return links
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
    if Setting("screen", "top") = ""
        return Record()
    links := Profiles()
    list := "", got := 0
    for l in links {
        list .= (A_Index > 1 ? "," : "") Json(l)
        got += l != "-"
    }
    if !got
        return Say("No profile came up. Open CS2Peek Macro and show it your scoreboard again.", 8000)
    Say("Sending…")
    try {
        req := Http("POST", SITE "/api/lobby/scan", '{"key":' Json(key) ',"links":[' list ']}')
        body := req.ResponseText
    } catch as e {
        return Say("cs2peek.com didn't answer. Press F8 again.", 6000)
    }
    if RegExMatch(body, '"found":(\d+),"total":(\d+)', &m)
        result := m[1] "/" m[2] " players in your lobby. The game plan is coming in your Steam chat."
    else
        result := RegExMatch(body, '"error":"([^"]+)"', &err) ? err[1] : "cs2peek.com answered " req.Status "."
    lastRun.Text := "Last time: " result
    Say(result, 8000)
}
