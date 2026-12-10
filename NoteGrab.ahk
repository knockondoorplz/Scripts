#Requires AutoHotkey v2.0
#SingleInstance Force

; NoteGrab.ahk (v3 - narrated + near-invisible)
; Left Ctrl + Left Alt + N          -> grab the newest note in the NOTES folder onto the clipboard
; Left Ctrl + Left Alt + Shift + N  -> (re)teach the click positions (window stays fully visible)
; Left-side keys on purpose: plain ^!n would ALSO fire on your >^>!n iCloud Notes launcher.
; HANDS OFF the keyboard until the tooltip says it's done - typing now would go into the note.

global Ini            := A_ScriptDir "\NoteGrab.ini"
global WinSpec        := "iCloud Notes ahk_class Chrome_WidgetWin_1"
global LoadDelay      := 4000   ; ms to let iCloud Notes finish loading after a fresh launch
global ClickWait      := 800    ; ms to let the page react after each click
global HideAlpha      := 1      ; 1 = nearly invisible, 255 = fully visible. If clicks stop landing, try 3-10.
global CloseIfLaunched := true  ; if the script had to open iCloud Notes, close it again afterward
global Narrate        := true
global Anchor         := Map("x", 40, "y", 40)   ; narration appears near your mouse (set on each run)

CoordMode("ToolTip", "Screen")

<^<!n::GrabLatestNote()
<^<!+n::Calibrate()

Say(msg, hold := 0) {
    if !Narrate
        return
    ToolTip(msg, Anchor["x"] + 24, Anchor["y"] + 24)
    if hold
        SetTimer(() => ToolTip(), -hold)
}

LoadPos() {
    pos := Map()
    for k in ["foldX", "foldY", "noteX", "noteY", "bodyX", "bodyY"] {
        v := IniRead(Ini, "pos", k, "")
        if (v = "")
            return 0
        pos[k] := Integer(v)
    }
    return pos
}

Calibrate() {
    CoordMode("Mouse", "Screen")
    MouseGetPos(&ax, &ay)
    Anchor["x"] := ax
    Anchor["y"] := ay

    hwnd := WinExist(WinSpec)
    if !hwnd {
        Say("Opening iCloud Notes...")
        Run('wt -p "iCloud Notes"')
        hwnd := WinWait(WinSpec, , 20)
        if !hwnd {
            Say("Couldn't open iCloud Notes.", 2500)
            return false
        }
        Sleep(LoadDelay)
    }
    WinActivate("ahk_id " hwnd)
    WinWaitActive("ahk_id " hwnd, , 3)
    CoordMode("Mouse", "Window")
    steps := [["fold", "the NOTES folder in the sidebar"]
            , ["note", "the TOP note in the list"]
            , ["body", "inside the note's text area"]]
    for i, s in steps {
        Say("Teaching " i "/3 - click " s[2])
        KeyWait("LButton", "D")
        KeyWait("LButton")
        MouseGetPos(&x, &y)       ; window-relative because of CoordMode above
        IniWrite(x, Ini, "pos", s[1] "X")
        IniWrite(y, Ini, "pos", s[1] "Y")
        Sleep(600)
    }
    Say("Saved! Press Left Ctrl + Left Alt + N to grab the newest note.", 3000)
    return true
}

GrabLatestNote() {
    CoordMode("Mouse", "Screen")
    MouseGetPos(&ox, &oy)
    Anchor["x"] := ox
    Anchor["y"] := oy
    prev := WinExist("A")                 ; the window you were in

    pos := LoadPos()
    if !pos {
        Say("No saved click positions yet - teaching first...", 1500)
        Sleep(1200)
        if !Calibrate()
            return
        pos := LoadPos()
        if !pos
            return
    }

    hwnd := WinExist(WinSpec)
    launched := false
    if !hwnd {
        Say("Opening iCloud Notes...")
        Run('wt -p "iCloud Notes"')
        hwnd := WinWait(WinSpec, , 20)
        if !hwnd {
            Say("Couldn't open iCloud Notes.", 2500)
            return
        }
        launched := true
    }

    wasMin := (WinGetMinMax("ahk_id " hwnd) = -1)
    saved := ClipboardAll()
    A_Clipboard := ""
    ok := false
    fail := ""

    try {
        if (HideAlpha < 255)
            WinSetTransparent(HideAlpha, "ahk_id " hwnd)
        if launched {
            Say("Waiting for iCloud Notes to load...")
            Sleep(LoadDelay)
        }
        WinActivate("ahk_id " hwnd)
        if !WinWaitActive("ahk_id " hwnd, , 3)
            throw Error("couldn't focus iCloud Notes")

        CoordMode("Mouse", "Window")
        Say("Opening the Notes folder...")
        Click(pos["foldX"] " " pos["foldY"])
        Sleep(ClickWait)

        Say("Opening the newest note...")
        Click(pos["noteX"] " " pos["noteY"])
        Sleep(ClickWait + 300)

        Say("Selecting the text...")
        Click(pos["bodyX"] " " pos["bodyY"])
        Sleep(300)
        if !WinActive("ahk_id " hwnd)         ; safety: never send Ctrl+A/C to the wrong window
            throw Error("focus moved away - aborted")
        Send("^a")
        Sleep(150)
        Say("Copying...")
        Send("^c")
        ok := ClipWait(1.5)
    } catch as err {
        fail := err.Message
    } finally {
        if WinExist("ahk_id " hwnd) {
            WinSetTransparent("Off", "ahk_id " hwnd)
            if (launched && CloseIfLaunched)
                WinClose("ahk_id " hwnd)
            else if wasMin
                WinMinimize("ahk_id " hwnd)
        }
        CoordMode("Mouse", "Screen")
        MouseMove(ox, oy, 0)                  ; mouse goes back where it was
        if (prev && prev != hwnd && WinExist("ahk_id " prev))
            WinActivate("ahk_id " prev)       ; so does your focus
    }

    if ok {
        Say("Done - copied " StrLen(A_Clipboard) " characters. Clipboard set.", 2500)
    } else {
        A_Clipboard := saved
        Say("Nothing copied" (fail != "" ? ": " fail : " - page may have lagged, or the note is empty. Try again."), 3500)
    }
}