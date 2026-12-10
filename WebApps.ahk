#Requires AutoHotkey v2.0
#SingleInstance Force

; WebApps.ahk - web apps as Edge app windows.
;   * MenuHotkey pops a tiny menu at your cursor: wheel / arrows move, click or Enter launches,
;     or type part of a name (no emoji needed). Esc or clicking away closes it.
;   * zNAME hotstrings still work as the backup route.
;   * Type zapps to open the manager (add / remove / sync to Terminal).
; The list lives in WebApps.txt next to this script (name|url|trigger|emoji per line).

; ---------------------------------------------------------------- settings
global MenuHotkey       := ">^>!x"   ; RCtrl+RAlt+X - change whenever you like
global AutoLaunchSingle := true      ; typing narrows to exactly one app -> launch it right away
global PopRows          := 7         ; visible rows in the popup
global PopW             := 210
global PopBg            := "14161c"
global PopEditBg        := "1e2230"
global PopFg            := "d7dbe6"
global PopSel           := "2f6fed"
global PopSelFg         := "ffffff"
global PopAlpha         := 242       ; 0-255

global DataFile   := A_ScriptDir "\WebApps.txt"
global EdgePath   := FindEdge()
global Apps       := []
global ManagerGui := 0
global Pop        := 0
global PS         := Map("sel", 1, "top", 1, "view", [], "rows", [], "ed", 0, "t0", 0)

InitData()
LoadApps()
for a in Apps
    RegisterOne(a)
Hotstring(":*:zapps", ShowManager)
Hotkey(MenuHotkey, ShowPopup)

; ---------------------------------------------------------------- launching
FindEdge() {
    for p in [EnvGet("ProgramFiles(x86)") "\Microsoft\Edge\Application\msedge.exe"
            , EnvGet("ProgramFiles") "\Microsoft\Edge\Application\msedge.exe"]
        if FileExist(p)
            return p
    MsgBox("Couldn't find msedge.exe - edit FindEdge() to point at your browser.", "WebApps", 48)
    ExitApp()
}

LaunchApp(url) {
    Run('"' EdgePath '" --app=' url)
}

RegisterOne(a) {
    url := a["url"]
    Hotstring(":*:" a["trig"], (*) => LaunchApp(url), "On")
}

; ---------------------------------------------------------------- data file
InitData() {
    if FileExist(DataFile)
        return
    seed := "
    (LTrim
        Claude|https://claude.ai/new|zclaude|✳️
        ChatGPT|https://chatgpt.com|zchatgpt|🌀
        Gemini|https://gemini.google.com|zgemini|♊
        Copilot|https://copilot.microsoft.com|zcopilot|🛩️
        YouTube|https://www.youtube.com|zyoutube|📺
        Spotify|https://open.spotify.com|zspotify|🎧
        Perplexity|https://www.perplexity.ai|zperplexity|🔮
        Grok|https://grok.com|zgrok|🛸
        DeepSeek|https://chat.deepseek.com|zdeepseek|🐋
        Pinterest|https://www.pinterest.com|zpinterest|📌
        GitHub|https://github.com|zgithub|🐙
        Khan Academy|https://www.khanacademy.org|zkhan|🎓
        Bitwarden|https://vault.bitwarden.com|zbitwarden|🔐
        Gmail|https://mail.google.com|zgmail|📬
        Translate|https://translate.google.com|ztranslate|🌐
    )"
    FileAppend(seed, DataFile, "UTF-8-RAW")
}

LoadApps() {
    Apps.Length := 0
    for line in StrSplit(FileRead(DataFile, "UTF-8"), "`n", "`r") {
        p := StrSplit(line, "|")
        if (p.Length >= 3 && Trim(p[1]) != "")
            Apps.Push(Map("name", Trim(p[1]), "url", Trim(p[2]), "trig", StrLower(Trim(p[3]))
                        , "emoji", p.Length >= 4 ? Trim(p[4]) : ""))
    }
}

SaveApps() {
    out := ""
    for a in Apps
        out .= a["name"] "|" a["url"] "|" a["trig"] "|" a["emoji"] "`n"
    f := FileOpen(DataFile, "w", "UTF-8-RAW")
    f.Write(out)
    f.Close()
}

IndexByTrig(trig) {
    for i, a in Apps
        if (a["trig"] = trig)
            return i
    return 0
}

FindConflict(trig) {
    if (trig = "zapps")
        return "zapps is reserved for this manager."
    for a in Apps {
        t := a["trig"]
        if (t = trig)
            return a["name"] " already uses " t "."
        if (InStr(t, trig) = 1 || InStr(trig, t) = 1)
            return t " (" a["name"] ") overlaps with " trig ". The shorter one fires the instant it's typed and would eat the longer one."
    }
    return ""
}

; ---------------------------------------------------------------- cursor popup
ShowPopup(*) {
    global Pop
    if Pop {
        ClosePopup()
        return
    }
    CoordMode("Mouse", "Screen")
    MouseGetPos(&mx, &my)

    g := Gui("+AlwaysOnTop -Caption +ToolWindow +Border", "AppPopup")
    g.BackColor := PopBg
    g.MarginX := 6
    g.MarginY := 6
    g.SetFont("s10 c" PopFg, "Segoe UI")
    ed := g.Add("Edit", "w" PopW " h24 -E0x200 Background" PopEditBg " c" PopFg)
    try SendMessage(0x1501, true, StrPtr("type to filter..."), ed)   ; greyed hint text

    rows := []
    Loop PopRows {
        yopt := (A_Index = 1) ? "y+4" : "y+0"
        t := g.Add("Text", "xm " yopt " w" PopW " h24 +0x200 +0x100 Background" PopBg, "")
        t.OnEvent("Click", PopClickRow.Bind(A_Index))
        rows.Push(t)
    }

    Pop := g
    PS["ed"] := ed
    PS["rows"] := rows
    PS["t0"] := A_TickCount
    ed.OnEvent("Change", (*) => PopFilter())
    g.OnEvent("Escape", (*) => ClosePopup())
    PopFilter()

    ; size it hidden first, then place it at the cursor and keep it on that monitor
    g.Show("Hide")
    g.GetPos(, , &w, &h)
    x := mx - 20
    y := my - 20
    Loop MonitorGetCount() {
        MonitorGetWorkArea(A_Index, &ml, &mt, &mr, &mb)
        if (mx >= ml && mx < mr && my >= mt && my < mb) {
            x := Max(ml, Min(x, mr - w))
            y := Max(mt, Min(y, mb - h))
            break
        }
    }
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", g.Hwnd, "Int", 33, "Int*", 2, "Int", 4)  ; rounded corners (Win11)
    g.Show("x" x " y" y)
    WinSetTransparent(PopAlpha, "ahk_id " g.Hwnd)
    WinActivate("ahk_id " g.Hwnd)
    ed.Focus()
    SetTimer(PopWatch, 120)
}

PopFilter() {
    f := StrLower(Trim(PS["ed"].Value))
    view := []
    for a in Apps
        if (f = "" || InStr(StrLower(a["name"]), f) = 1)
            view.Push(a)
    if (f != "") {
        for a in Apps {
            pos := InStr(StrLower(a["name"]), f)
            if (pos > 1 || (pos = 0 && InStr(a["trig"], f)))
                view.Push(a)
        }
    }
    PS["view"] := view
    PS["sel"] := 1
    PS["top"] := 1
    if (AutoLaunchSingle && f != "" && view.Length = 1) {
        PopLaunch(1)
        return
    }
    PopRender()
}

PopRender() {
    view := PS["view"]
    sel  := PS["sel"]
    top  := PS["top"]
    for i, t in PS["rows"] {
        idx := top + i - 1
        on := false
        if (idx <= view.Length) {
            a := view[idx]
            t.Value := "  " (a["emoji"] != "" ? a["emoji"] "  " : "") a["name"]
            on := (idx = sel)
        } else {
            t.Value := ""
        }
        t.Opt("Background" (on ? PopSel : PopBg))
        t.SetFont("c" (on ? PopSelFg : PopFg))
        t.Redraw()
    }
}

PopMove(d) {
    view := PS["view"]
    if (view.Length = 0)
        return
    sel := PS["sel"] + d
    if (sel < 1)
        sel := view.Length
    else if (sel > view.Length)
        sel := 1
    top := PS["top"]
    if (sel < top)
        top := sel
    else if (sel > top + PopRows - 1)
        top := sel - PopRows + 1
    PS["sel"] := sel
    PS["top"] := Max(1, top)
    PopRender()
}

PopLaunch(idx := 0) {
    view := PS["view"]
    if !idx
        idx := PS["sel"]
    if (idx < 1 || idx > view.Length)
        return
    url := view[idx]["url"]
    ClosePopup()
    LaunchApp(url)
}

PopClickRow(i, *) {
    PopLaunch(PS["top"] + i - 1)
}

PopWatch() {
    if !Pop {
        SetTimer(PopWatch, 0)
        return
    }
    if (A_TickCount - PS["t0"] < 400)
        return
    if !WinActive("ahk_id " Pop.Hwnd)
        ClosePopup()
}

ClosePopup() {
    global Pop
    SetTimer(PopWatch, 0)
    if Pop {
        Pop.Destroy()
        Pop := 0
    }
}

; ---------------------------------------------------------------- manager GUI (zapps)
ShowManager(*) {
    global ManagerGui
    if ManagerGui {
        ManagerGui.Show()
        return
    }
    g := Gui("+AlwaysOnTop", "Web Apps")
    ManagerGui := g
    g.SetFont("s10")
    g.Add("Text", , "Double-click a row to launch it. Triggers fire the instant you type them.")
    lv := g.Add("ListView", "r16 w660 -Multi", ["App", "Trigger", "URL"])
    btnAdd  := g.Add("Button", "w110", "Add...")
    btnDel  := g.Add("Button", "x+8 w110", "Remove")
    btnSync := g.Add("Button", "x+8 w160", "Sync to Terminal")
    btnX    := g.Add("Button", "x+8 w90", "Close")

    Refresh(*) {
        lv.Delete()
        for a in Apps
            lv.Add(, a["emoji"] " " a["name"], a["trig"], a["url"])
        lv.ModifyCol(1, 170)
        lv.ModifyCol(2, 110)
        lv.ModifyCol(3, 340)
    }

    DoLaunch(ctrl, row) {
        idx := row ? IndexByTrig(lv.GetText(row, 2)) : 0
        if idx
            LaunchApp(Apps[idx]["url"])
    }

    DoRemove(*) {
        row := lv.GetNext(0)
        if !row {
            MsgBox("Select a row first.", "Hold up", 48)
            return
        }
        idx := IndexByTrig(lv.GetText(row, 2))
        if !idx
            return
        a := Apps[idx]
        if (MsgBox("Remove " a["name"] " (" a["trig"] ")?", "Confirm", "YesNo Icon?") != "Yes")
            return
        Hotstring(":*:" a["trig"], , "Off")
        Apps.RemoveAt(idx)
        SaveApps()
        Refresh()
    }

    DoSync(*) {
        ps1 := A_ScriptDir "\Add-AppProfiles.ps1"
        if !FileExist(ps1) {
            MsgBox("Put Add-AppProfiles.ps1 next to this script first.", "Sync", 48)
            return
        }
        code := RunWait('pwsh -NoProfile -ExecutionPolicy Bypass -File "' ps1 '"', , "Hide")
        MsgBox(code = 0 ? "Terminal profiles synced. (A settings.json backup was saved next to it.)"
                        : "Sync failed. Run the .ps1 in a PowerShell window to see the error.", "Sync")
    }

    lv.OnEvent("DoubleClick", DoLaunch)
    btnAdd.OnEvent("Click", (*) => ShowAddDialog(Refresh))
    btnDel.OnEvent("Click", DoRemove)
    btnSync.OnEvent("Click", DoSync)
    btnX.OnEvent("Click", CloseManager)
    g.OnEvent("Close", CloseManager)
    g.OnEvent("Escape", CloseManager)
    Refresh()
    g.Show()
}

CloseManager(*) {
    global ManagerGui
    ManagerGui.Destroy()
    ManagerGui := 0
}

; ---------------------------------------------------------------- add dialog
ShowAddDialog(onDone) {
    d := Gui("+AlwaysOnTop", "Add Web App")
    d.SetFont("s10")
    d.Add("Text", , "Name:")
    eName := d.Add("Edit", "w320")
    d.Add("Text", , "URL:")
    eUrl := d.Add("Edit", "w320", "https://")
    d.Add("Text", , "Trigger (fires instantly when typed):")
    eTrig := d.Add("Edit", "w320")
    d.Add("Text", , "Emoji (optional, display only):")
    eEmoji := d.Add("Edit", "w320")
    btnOk := d.Add("Button", "Default w100", "Add")
    btnNo := d.Add("Button", "x+8 w100", "Cancel")
    st := Map("auto", "")

    Suggest(*) {
        if (eTrig.Value = "" || eTrig.Value = st["auto"]) {
            st["auto"] := "z" StrLower(RegExReplace(eName.Value, "[^A-Za-z0-9]"))
            eTrig.Value := st["auto"]
        }
    }

    DoAdd(*) {
        name := Trim(eName.Value)
        url  := Trim(eUrl.Value)
        trig := StrLower(Trim(eTrig.Value))
        if (name = "" || trig = "" || !RegExMatch(url, "i)^https?://.+")) {
            MsgBox("Need a name, a full URL (https://...), and a trigger.", "Hold up", 48)
            return
        }
        if InStr(name url trig eEmoji.Value, "|") {
            MsgBox("Please don't use the | character.", "Hold up", 48)
            return
        }
        clash := FindConflict(trig)
        if (clash != "") {
            MsgBox(clash, "Trigger conflict", 48)
            return
        }
        app := Map("name", name, "url", url, "trig", trig, "emoji", Trim(eEmoji.Value))
        Apps.Push(app)
        SaveApps()
        RegisterOne(app)
        d.Destroy()
        onDone()
    }

    eName.OnEvent("Change", Suggest)
    btnOk.OnEvent("Click", DoAdd)
    btnNo.OnEvent("Click", (*) => d.Destroy())
    d.OnEvent("Close", (*) => d.Destroy())
    d.OnEvent("Escape", (*) => d.Destroy())
    d.Show()
}

; ---------------------------------------------------------------- popup keys (only while it's open)
#HotIf Pop
WheelUp::PopMove(-1)
WheelDown::PopMove(1)
Up::PopMove(-1)
Down::PopMove(1)
Enter::PopLaunch()
NumpadEnter::PopLaunch()
#HotIf