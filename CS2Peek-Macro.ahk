; CS2Peek macro: one key in a CS2 match sends your lobby to cs2peek.com (the console's status and the Steam profile of
; each scoreboard row), then the CS2Peek bot sends the game plan to your Steam chat.
; F7 records where things are on your screen (once), F8 sends. Clicks and key presses only: it never reads or
; changes the game's memory or files, and it only talks to cs2peek.com.
#Requires AutoHotkey v2.0
#SingleInstance Force
;@Ahk2Exe-SetName CS2Peek Macro
;@Ahk2Exe-SetDescription CS2Peek Macro
;@Ahk2Exe-SetCopyright MIT License
;@Ahk2Exe-SetVersion 1.0.0

VERSION := "1.0.0"
SITE := "https://cs2peek.com"
INI := A_ScriptDir "\cs2peek.ini"

CoordMode "Mouse", "Screen"
CoordMode "ToolTip", "Screen"
SendMode "Event"
; Games miss inputs sent faster than a frame.
SetKeyDelay 20, 20
SetMouseDelay 20

A_IconTip := "CS2Peek macro: F8 in a CS2 match (F7 to record your screen)"
A_TrayMenu.Insert("1&", "Change my CS2Peek key", (*) => AskKey())
A_TrayMenu.Insert("2&", "Help", (*) => Run(SITE "/bot#macro"))
A_TrayMenu.Insert("3&")

#HotIf WinActive("ahk_exe cs2.exe")
F7::Record()
F8::Send_()
#HotIf

Say(text, ms := 0) {
    ToolTip "CS2Peek: " text, 20, 20
    if ms
        SetTimer () => ToolTip(), -ms
}

Setting(section, k, default := "") => IniRead(INI, section, k, default)

AskKey() {
    r := InputBox("Paste your CS2Peek macro key (cs2peek.com/bot, signed in with Steam).", "CS2Peek macro", "w420 h120", Setting("cs2peek", "key"))
    if r.Result = "OK" && RegExMatch(r.Value, "^\s*(7656119\d{10}\.[\w-]{22})\s*$", &m)
        IniWrite m[1], INI, "cs2peek", "key"
    else if r.Result = "OK"
        MsgBox "That isn't a CS2Peek macro key. Copy it again from cs2peek.com/bot.", "CS2Peek macro"
}

; The next left or right click: where it was, and which button.
NextClick(step) {
    Say(step)
    loop {
        for b in ["LButton", "RButton"] {
            if GetKeyState(b, "P") {
                MouseGetPos &x, &y
                KeyWait b
                return { x: x, y: y, right: b = "RButton" }
            }
        }
        Sleep 10
    }
}

Record() {
    me := NextClick("1/6 Hold Tab, right-click for the cursor, then click YOUR name on the scoreboard.")
    item := NextClick("2/6 Click 'Steam profile' in the menu.")
    url := NextClick("3/6 In the Steam overlay, click the page address. No address? Right-click an empty spot of the page.")
    pick := url.right ? NextClick("3/6 Click 'Copy Page URL'.") : url
    top := NextClick("4/6 Close the overlay (Shift+Tab), open the scoreboard again and click the 1st player of the TOP team.")
    second := NextClick("5/6 Click the 2nd player of the TOP team.")
    bottom := NextClick("6/6 Click the 1st player of the BOTTOM team.")
    for k, v in Map("x", me.x, "menuX", item.x - me.x, "menuY", item.y - me.y, "urlX", url.x, "urlY", url.y, "copyMenu", url.right, "copyX", pick.x, "copyY", pick.y, "top", top.y, "step", second.y - top.y, "bottom", bottom.y)
        IniWrite v, INI, "screen", k
    Say("saved. Press Esc, then F8 to try it.", 6000)
}

; The status block CS2 just wrote to its console log (launch option -condebug), timestamps off.
ReadStatus() {
    path := RegExReplace(WinGetProcessPath("ahk_exe cs2.exe"), "i)\\bin\\win64\\cs2\.exe$", "\csgo\console.log")
    if !FileExist(path)
        return ""
    before := FileGetSize(path)
    Send "{" Setting("cs2peek", "statusKey", "F9") "}"
    loop 40 {
        Sleep 50
        if FileGetSize(path) <= before
            continue
        f := FileOpen(path, "r", "UTF-8")
        f.Pos := before
        text := f.Read()
        f.Close()
        if InStr(text, "#end")
            return RegExReplace(text, "m)^\d\d/\d\d \d\d:\d\d:\d\d\s+")
    }
    return ""
}

; The Steam profile link of each scoreboard row, in order; "-" for a row without one (a bot, an empty slot).
Profiles() {
    p := Map()
    for k in ["x", "menuX", "menuY", "urlX", "urlY", "copyMenu", "copyX", "copyY", "top", "step", "bottom"]
        p[k] := Integer(Setting("screen", k, 0))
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
            Say("profile " links.Length + 1 "…")
            Send "{Tab down}"
            Sleep wait["board"]
            Click "Right"
            Sleep wait["board"]
            Click p["x"], y
            Sleep wait["menu"]
            Click p["x"] + p["menuX"], y + p["menuY"]
            Sleep wait["overlay"]
            A_Clipboard := ""
            if p["copyMenu"] {
                Click p["urlX"], p["urlY"], "Right"
                Sleep wait["menu"]
                Click p["copyX"], p["copyY"]
            } else {
                Click p["urlX"], p["urlY"]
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

Send_() {
    if !RegExMatch(Setting("cs2peek", "key"), "^7656119\d{10}\.[\w-]{22}$")
        AskKey()
    key := Setting("cs2peek", "key")
    if !key
        return
    if Setting("screen", "top") = ""
        return Say("press F7 first to record your screen.", 5000)
    status := ReadStatus()
    if status = ""
        return Say("no status in CS2's console log. Add -condebug to CS2's launch options and type   bind F9 status   in the console once.", 10000)
    links := Profiles()
    list := ""
    for l in links
        list .= (A_Index > 1 ? "," : "") Json(l)
    Say("sending…")
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(5000, 5000, 10000, 60000)
        req.Open("POST", SITE "/api/lobby/scan", false)
        req.SetRequestHeader("Content-Type", "application/json")
        req.SetRequestHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) CS2PeekMacro/" VERSION)
        req.Send('{"key":' Json(key) ',"text":' Json(status) ',"links":[' list ']}')
        body := req.ResponseText
    } catch as e {
        return Say("cs2peek.com didn't answer (" e.Message "). Try again.", 6000)
    }
    if RegExMatch(body, '"found":(\d+),"total":(\d+)', &m)
        Say(m[1] "/" m[2] " in your lobby (cs2peek.com/live). The game plan is coming in Steam chat.", 8000)
    else
        Say(RegExMatch(body, '"error":"([^"]+)"', &err) ? err[1] : "cs2peek.com answered " req.Status ".", 8000)
}
