#Requires AutoHotkey v2.0
#SingleInstance Force
CoordMode("Mouse", "Screen")

; ===== tweak these =====
global hueSpeed   := 540          ; degrees per second
global hueMin     := 140          ; aero range green -> blue. Full rainbow: 0 and 360
global hueMax     := 230
global tickMs     := 33           ; redraw interval (~30fps)
global maxTextW   := 500          ; text wraps at this width
global fontName   := "Ebola"      ; falls back to Segoe UI if not installed
global fontPt     := 9            ; font size in points
global cornerR    := 28           ; bubble roundness
global bodyTop    := 0xB03CB4F0   ; ARGB, top of the glass body
global bodyBot    := 0xB00C50AA   ; ARGB, bottom of the glass body
global followMode := false        ; Ctrl+Alt+F toggles (active note rides the cursor)
global followDX   := 28
global followDY   := 28

; ---- held notes (before paste) ----
global heldAlpha  := 235          ; 0-255, opacity while waiting to be pasted
global heldDrift  := 0.45         ; how lively held notes drift (0 = park them, 1 = same as floating)

; ---- bubble float after paste ----
global floatAlpha := 110          ; 0-255, how see-through floating bubbles get
global floatLife  := 25           ; seconds before a bubble pops. 0 = float forever
global floatSpeed := 1.0          ; 2.0 = twice as zippy
global popMs      := 450          ; pop fade time

global fontPx := fontPt * 96 / 72
global M := 12                    ; margin around bubble for the shadow
global padX := 18, padY := 14

; ===== state =====
global gdipToken := 0
global g_notes := []              ; every live note
global g_byHwnd := Map()
global g_queue := []              ; hotkeys drop requests here, the timer does the work
global g_active := ""
global g_heldCount := 0
global g_exiting := false
global g_fam := 0, g_font := 0, g_fmt := 0, g_mBmp := 0, g_mG := 0

DllCall("LoadLibrary", "str", "gdiplus")
si := Buffer(24, 0)
NumPut("uint", 1, si)
DllCall("gdiplus\GdiplusStartup", "ptr*", &gdipToken, "ptr", si, "ptr", 0)
InitText()
OnExit(Shutdown)
OnMessage(0x201, NoteDrag)        ; drag held notes from anywhere on them
SetTimer(Tick, tickMs)

; ===== hotkeys =====
^MButton::LiftSelection("^c")             ; copy selection into a new note
^!MButton::LiftSelection("^x")            ; cut selection into a new note
!MButton::PasteActive()                   ; paste the active note, then it floats away
^#!MButton::g_queue.Push(["closeall"])    ; pop everything

^!f:: {
    global followMode
    followMode := !followMode
    ToolTip("note follows cursor: " (followMode ? "ON" : "OFF"))
    SetTimer(() => ToolTip(), -900)
}

; Ctrl + wheel cycles the active note, but only while 2+ notes are held
; (otherwise Ctrl+wheel keeps zooming like normal)
#HotIf g_heldCount > 1
^WheelUp::CycleActive(-1)
^WheelDown::CycleActive(1)
#HotIf

LiftSelection(copyKey) {
    global g_active, g_queue, g_byHwnd

    ; clicking ON a held note just makes it the active note
    MouseGetPos(, , &under)
    if g_byHwnd.Has(under) {
        n := g_byHwnd[under]
        if (n.state = "held")
            g_active := n
        return
    }

    saved := ClipboardAll()
    A_Clipboard := ""
    Send(copyKey)
    if ClipWait(0.15) {
        txt := A_Clipboard
        A_Clipboard := saved
        if (txt != "") {
            MouseGetPos(&mx, &my)
            g_queue.Push(["lift", txt, mx, my])
            return
        }
    }
    A_Clipboard := saved
    Send("{MButton}")                     ; nothing selected: normal middle-click
}

PasteActive() {
    global g_active, g_queue
    if !(IsObject(g_active) && g_active.state = "held")
        return

    n := g_active
    pasteText := n.text
    saved := ClipboardAll()
    MouseGetPos(, , &win)
    if !WinActive("ahk_id " win) {
        WinActivate("ahk_id " win)
        WinWaitActive("ahk_id " win, , 0.5)
    }
    Send("{Alt up}")                      ; don't let the Alt in !MButton turn the click into an Alt+click
    Click()
    Sleep(30)
    A_Clipboard := pasteText
    pasted := false
    if ClipWait(0.5) {
        Send("^v")
        Sleep(150)
        pasted := true
    }
    A_Clipboard := saved
    if pasted {
        n.state := "floatq"               ; no longer "held"; the timer starts the float
        g_active := PickActive()
        g_queue.Push(["float", n])
    }
}

CycleActive(dir) {
    global g_notes, g_active
    held := []
    idx := 0
    for n in g_notes {
        if (n.state = "held") {
            held.Push(n)
            if (n == g_active)
                idx := held.Length
        }
    }
    if (held.Length < 2)
        return
    idx := Mod(idx - 1 + dir + held.Length, held.Length) + 1
    g_active := held[idx]
}

IsInputUnderMouse() {
    MouseGetPos(, , , &ctl)
    if RegExMatch(ctl, "i)^(Edit|RICHEDIT|Scintilla|ComboBox|TEdit)")
        return true
    return (A_Cursor = "IBeam")
}

PickActive() {
    global g_notes
    i := g_notes.Length
    while (i >= 1) {
        if (g_notes[i].state = "held")
            return g_notes[i]
        i--
    }
    return ""
}

NoteDrag(wParam, lParam, msg, hwnd) {
    global followMode, g_byHwnd, g_active
    if !g_byHwnd.Has(hwnd)
        return
    n := g_byHwnd[hwnd]
    if (n.state != "held" || (followMode && n == g_active))
        return
    PostMessage(0xA1, 2, 0, , "ahk_id " hwnd)   ; WM_NCLBUTTONDOWN, HTCAPTION
}

Shutdown(*) {
    global g_exiting, g_notes
    g_exiting := true
    SetTimer(Tick, 0)
    for n in g_notes {
        try n.gui.Destroy()
    }
    ; no GDI+ teardown on purpose: Windows frees it when the process ends, and it can't hang
}

; ===== the one timer that owns everything =====
Tick() {
    global g_queue, g_notes, g_active, g_exiting, g_heldCount
    if g_exiting
        return

    while (g_queue.Length) {
        cmd := g_queue.RemoveAt(1)
        try {
            switch cmd[1] {
                case "lift": BuildNote(cmd[2], cmd[3], cmd[4])
                case "float": StartFloat(cmd[2])
                case "close": CloseOne(cmd[2])
                case "closeall": CloseAll()
            }
        }
    }

    if !g_notes.Length {
        g_heldCount := 0
        return
    }

    cnt := 0
    for n in g_notes {
        if (n.state = "held")
            cnt++
    }
    g_heldCount := cnt

    now := A_TickCount
    i := g_notes.Length
    while (i >= 1) {
        n := g_notes[i]
        dead := false
        try dead := Step(n, now)
        if dead {
            DestroyNote(n)
            g_notes.RemoveAt(i)
            if (IsObject(g_active) && g_active == n)
                g_active := PickActive()
        }
        i--
    }
}

Step(n, now) {
    global followMode, followDX, followDY, g_active
    global floatAlpha, floatLife, floatSpeed, popMs, heldAlpha, heldDrift

    dt := Min((now - n.last) / 1000, 0.1)
    n.last := now
    t := (now - n.t0) / 1000

    ; ---- waiting to be pasted: drift gently ----
    if (n.state = "held") {
        ; active note rides the cursor in follow mode
        if (followMode && IsObject(g_active) && n == g_active) {
            MouseGetPos(&mx, &my)
            n.x := Max(0, Min(mx + followDX, A_ScreenWidth - n.W))
            n.y := Max(0, Min(my + followDY, A_ScreenHeight - n.H))
            n.fx := n.x
            n.fy := n.y
            Render(n, true, heldAlpha)
            return false
        }

        ; being dragged: stop drifting, adopt wherever the user put it
        MouseGetPos(, , &under)
        if (GetKeyState("LButton", "P") && under = n.hwnd) {
            WinGetPos(&x, &y, , , "ahk_id " n.hwnd)
            n.fx := x
            n.fy := y
            n.x := x
            n.y := y
            Render(n, false, heldAlpha)
            return false
        }

        Drift(n, dt, t, floatSpeed * heldDrift)
        Render(n, true, heldAlpha)
        return false
    }

    if (n.state = "floatq") {
        Render(n, false, heldAlpha)
        return false
    }

    ; ---- floating / popping bubbles ----
    alpha := heldAlpha + (floatAlpha - heldAlpha) * Min(t / 1.2, 1)

    if (n.state = "float" && floatLife > 0 && t > floatLife) {
        n.state := "pop"
        n.tPop := now
    }
    if (n.state = "pop") {
        pk := (now - n.tPop) / popMs
        if (pk >= 1)
            return true
        alpha := alpha * (1 - pk)
    }

    Drift(n, dt, t, floatSpeed)
    Render(n, true, Round(alpha))
    return false
}

; slow drift + sway + bob, with soft bounces off the screen edges
Drift(n, dt, t, spd) {
    n.fx += (n.vx + 26 * Cos(t * 1.7 + n.ph1)) * spd * dt
    n.fy += (n.vy + 14 * Sin(t * 2.3 + n.ph2)) * spd * dt

    maxX := A_ScreenWidth - n.W
    maxY := A_ScreenHeight - n.H
    if (n.fx < 0) {
        n.fx := 0
        n.vx := Abs(n.vx)
    } else if (n.fx > maxX) {
        n.fx := maxX
        n.vx := -Abs(n.vx)
    }
    if (n.fy < 0) {
        n.fy := 0
        n.vy := Abs(n.vy)
    } else if (n.fy > maxY) {
        n.fy := maxY
        n.vy := -Abs(n.vy)
    }

    n.x := Round(n.fx)
    n.y := Round(n.fy)
}

; ===== lifecycle =====
BuildNote(text, mx, my) {
    global g_notes, g_byHwnd, g_active, g_font, g_fmt, g_mG
    global maxTextW, M, padX, padY, g_queue

    shown := RTrim(text, "`r`n`t ")
    if (shown = "")
        shown := " "

    ; measure with the shared scratch graphics
    lay := Buffer(16, 0)
    NumPut("float", 0, "float", 0, "float", maxTextW, "float", 10000, lay)
    bb := Buffer(16, 0)
    DllCall("gdiplus\GdipMeasureString", "ptr", g_mG, "wstr", shown, "int", -1, "ptr", g_font
        , "ptr", lay, "ptr", g_fmt, "ptr", bb, "ptr", 0, "ptr", 0)
    tw := NumGet(bb, 8, "float")
    th := NumGet(bb, 12, "float")

    n := {}
    n.text := text
    n.shown := shown
    n.state := "held"
    n.hueOff := Random(0, 359)
    n.last := A_TickCount
    n.t0 := A_TickCount
    n.th := Min(Ceil(th), A_ScreenHeight - 140)
    n.bw := Ceil(tw) + 2 + padX * 2
    n.bh := n.th + padY * 2
    n.W := n.bw + M * 2
    n.H := n.bh + M * 2

    ; 32-bit top-down DIB + premultiplied GDI+ bitmap on top of it
    n.hdc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr")
    bi := Buffer(40, 0)
    NumPut("uint", 40, bi, 0)
    NumPut("int", n.W, bi, 4)
    NumPut("int", -n.H, bi, 8)
    NumPut("ushort", 1, bi, 12)
    NumPut("ushort", 32, bi, 14)
    bits := 0
    n.hbm := DllCall("CreateDIBSection", "ptr", n.hdc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", 0, "uint", 0, "ptr")
    n.old := DllCall("SelectObject", "ptr", n.hdc, "ptr", n.hbm, "ptr")
    bmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", n.W, "int", n.H, "int", n.W * 4, "int", 0xE200B, "ptr", bits, "ptr*", &bmp)
    n.bmp := bmp
    gfx := 0
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bmp, "ptr*", &gfx)
    n.gfx := gfx
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", gfx, "int", 4)
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", gfx, "int", 4)

    BuildBackground(n)

    n.x := Max(0, Min(mx + 15, A_ScreenWidth - n.W))
    n.y := Max(0, Min(my + 15, A_ScreenHeight - n.H))

    ; float state, used from the moment it's lifted
    n.fx := n.x
    n.fy := n.y
    n.vx := Random(10, 22) * (Random(0, 1) ? 1 : -1)
    n.vy := Random(8, 18) * (Random(0, 1) ? 1 : -1)
    n.ph1 := Random(0, 628) / 100
    n.ph2 := Random(0, 628) / 100

    g := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x80000 +E0x08000000")
    g.OnEvent("ContextMenu", (*) => g_queue.Push(["close", n]))
    g.Show("NA x" n.x " y" n.y " w" n.W " h" n.H)
    n.gui := g
    n.hwnd := g.Hwnd

    g_notes.Push(n)
    g_byHwnd[n.hwnd] := n
    g_active := n
    Render(n, true, 255)
}

StartFloat(n) {
    WinGetPos(&x, &y, , , "ahk_id " n.hwnd)       ; where it is right now
    n.fx := x
    n.fy := y
    n.state := "float"
    n.t0 := A_TickCount
    n.last := A_TickCount
    n.vx := Random(15, 35) * (Random(0, 1) ? 1 : -1)
    n.vy := -Random(18, 40)                        ; bubbles rise
    n.ph1 := Random(0, 628) / 100
    n.ph2 := Random(0, 628) / 100
    try WinSetExStyle("+0x20", "ahk_id " n.hwnd)  ; click-through while floating
}

CloseOne(n) {
    global g_notes, g_active
    DestroyNote(n)
    Loop g_notes.Length {
        if (g_notes[A_Index] == n) {
            g_notes.RemoveAt(A_Index)
            break
        }
    }
    if (IsObject(g_active) && g_active == n)
        g_active := PickActive()
}

CloseAll() {
    global g_notes, g_byHwnd, g_active
    for n in g_notes
        DestroyNote(n)
    g_notes.Length := 0
    g_byHwnd.Clear()
    g_active := ""
}

DestroyNote(n) {
    global g_byHwnd
    if !n.HasProp("hdc") || !n.hdc
        return
    try g_byHwnd.Delete(n.hwnd)
    try n.gui.Destroy()                           ; window first so nothing is using the DC
    if n.gfx
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", n.gfx)
    if n.bmp
        DllCall("gdiplus\GdipDisposeImage", "ptr", n.bmp)
    if n.bg
        DllCall("gdiplus\GdipDisposeImage", "ptr", n.bg)
    DllCall("SelectObject", "ptr", n.hdc, "ptr", n.old)
    DllCall("DeleteObject", "ptr", n.hbm)
    DllCall("DeleteDC", "ptr", n.hdc)
    n.gfx := 0, n.bmp := 0, n.bg := 0, n.hdc := 0
}

; ===== drawing =====
InitText() {
    global g_fam, g_font, g_fmt, g_mBmp, g_mG, fontName, fontPx
    g_fam := 0
    st := DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", fontName, "ptr", 0, "ptr*", &g_fam)
    if (st != 0 || !g_fam) {
        g_fam := 0
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Segoe UI", "ptr", 0, "ptr*", &g_fam)
    }
    g_font := 0
    DllCall("gdiplus\GdipCreateFont", "ptr", g_fam, "float", fontPx, "int", 0, "int", 2, "ptr*", &g_font)
    g_fmt := 0
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0, "ushort", 0, "ptr*", &g_fmt)
    DllCall("gdiplus\GdipSetStringFormatTrimming", "ptr", g_fmt, "int", 4)   ; ellipsis if it can't fit
    g_mBmp := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", 1, "int", 1, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &g_mBmp)
    g_mG := 0
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", g_mBmp, "ptr*", &g_mG)
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g_mG, "int", 4)
}

BuildBackground(n) {
    global bodyTop, bodyBot, cornerR, M
    bg := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", n.W, "int", n.H, "int", 0, "int", 0xE200B, "ptr", 0, "ptr*", &bg)
    n.bg := bg
    g := 0
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", bg, "ptr*", &g)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 4)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0x00000000)

    ; soft drop shadow
    Loop 8 {
        i := 9 - A_Index
        p := RoundPath(M - i, M - i + 3, n.bw + i * 2, n.bh + i * 2, cornerR + i)
        b := Solid(0x0C000000)
        DllCall("gdiplus\GdipFillPath", "ptr", g, "ptr", b, "ptr", p)
        DllCall("gdiplus\GdipDeleteBrush", "ptr", b)
        DllCall("gdiplus\GdipDeletePath", "ptr", p)
    }

    ; glass body
    body := RoundPath(M, M, n.bw, n.bh, cornerR)
    bb := LineBrush(M, M, n.bw, n.bh, bodyTop, bodyBot)
    DllCall("gdiplus\GdipFillPath", "ptr", g, "ptr", bb, "ptr", body)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", bb)

    ; gloss strip
    gh := n.bh * 0.48
    gloss := RoundPath(M + 4, M + 3, n.bw - 8, gh, cornerR - 4)
    gb := LineBrush(M + 4, M + 3, n.bw - 8, gh, 0x80FFFFFF, 0x0CFFFFFF)
    DllCall("gdiplus\GdipFillPath", "ptr", g, "ptr", gb, "ptr", gloss)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", gb)
    DllCall("gdiplus\GdipDeletePath", "ptr", gloss)

    ; glassy rim
    pen := 0
    DllCall("gdiplus\GdipCreatePen1", "uint", 0xC8FFFFFF, "float", 1.6, "int", 2, "ptr*", &pen)
    DllCall("gdiplus\GdipDrawPath", "ptr", g, "ptr", pen, "ptr", body)
    DllCall("gdiplus\GdipDeletePen", "ptr", pen)
    DllCall("gdiplus\GdipDeletePath", "ptr", body)

    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
}

Render(n, withPos, alpha) {
    global g_font, g_fmt, g_active, g_heldCount, cornerR
    global hueSpeed, hueMin, hueMax, maxTextW, M, padX, padY

    if (!n.hdc || !n.gfx || !n.bg)
        return
    g := n.gfx

    DllCall("gdiplus\GdipGraphicsClear", "ptr", g, "uint", 0x00000000)
    DllCall("gdiplus\GdipDrawImageI", "ptr", g, "ptr", n.bg, "int", 0, "int", 0)

    ; bright rim marks the active note when you're holding several
    if (n.state = "held" && g_heldCount > 1 && IsObject(g_active) && n == g_active) {
        ring := RoundPath(M, M, n.bw, n.bh, cornerR)
        pen := 0
        DllCall("gdiplus\GdipCreatePen1", "uint", 0xFFFFFFFF, "float", 3.0, "int", 2, "ptr*", &pen)
        DllCall("gdiplus\GdipDrawPath", "ptr", g, "ptr", pen, "ptr", ring)
        DllCall("gdiplus\GdipDeletePen", "ptr", pen)
        DllCall("gdiplus\GdipDeletePath", "ptr", ring)
    }

    ; rainbow text with a dark shadow
    phase := A_TickCount / 1000 * hueSpeed + n.hueOff
    if (hueMax - hueMin >= 360)
        hue := Mod(phase, 360)
    else
        hue := hueMin + (hueMax - hueMin) * (0.5 + 0.5 * Sin(phase * 0.0174533))
    rgb := HSL2RGB(hue, 1.0, 0.78)

    rc := Buffer(16, 0)
    NumPut("float", M + padX + 1, "float", M + padY + 1, "float", maxTextW, "float", n.th, rc)
    sb := Solid(0x90000000)
    DllCall("gdiplus\GdipDrawString", "ptr", g, "wstr", n.shown, "int", -1, "ptr", g_font, "ptr", rc, "ptr", g_fmt, "ptr", sb)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", sb)
    NumPut("float", M + padX, "float", M + padY, "float", maxTextW, "float", n.th, rc)
    tb := Solid(0xFF000000 | rgb)
    DllCall("gdiplus\GdipDrawString", "ptr", g, "wstr", n.shown, "int", -1, "ptr", g_font, "ptr", rc, "ptr", g_fmt, "ptr", tb)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", tb)

    ; push to screen (alpha = whole-bubble transparency)
    pt := Buffer(8, 0)
    NumPut("int", n.x, "int", n.y, pt)
    sz := Buffer(8, 0)
    NumPut("int", n.W, "int", n.H, sz)
    src := Buffer(8, 0)
    blend := Buffer(4, 0)
    NumPut("uchar", 0, "uchar", 0, "uchar", Max(0, Min(255, alpha)), "uchar", 1, blend)
    DllCall("UpdateLayeredWindow", "ptr", n.hwnd, "ptr", 0, "ptr", (withPos ? pt.Ptr : 0)
        , "ptr", sz, "ptr", n.hdc, "ptr", src, "uint", 0, "ptr", blend, "uint", 2)
}

RoundPath(x, y, w, h, r) {
    r := Max(1, Min(r, w / 2, h / 2))
    d := r * 2
    p := 0
    DllCall("gdiplus\GdipCreatePath", "int", 0, "ptr*", &p)
    DllCall("gdiplus\GdipAddPathArc", "ptr", p, "float", x, "float", y, "float", d, "float", d, "float", 180, "float", 90)
    DllCall("gdiplus\GdipAddPathArc", "ptr", p, "float", x + w - d, "float", y, "float", d, "float", d, "float", 270, "float", 90)
    DllCall("gdiplus\GdipAddPathArc", "ptr", p, "float", x + w - d, "float", y + h - d, "float", d, "float", d, "float", 0, "float", 90)
    DllCall("gdiplus\GdipAddPathArc", "ptr", p, "float", x, "float", y + h - d, "float", d, "float", d, "float", 90, "float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "ptr", p)
    return p
}

Solid(argb) {
    b := 0
    DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &b)
    return b
}

LineBrush(x, y, w, h, c1, c2) {
    rc := Buffer(16, 0)
    NumPut("float", x, "float", y, "float", w, "float", Max(h, 1), rc)
    b := 0
    DllCall("gdiplus\GdipCreateLineBrushFromRect", "ptr", rc, "uint", c1, "uint", c2, "int", 1, "int", 0, "ptr*", &b)
    return b
}

HSL2RGB(h, s, l) {
    c := (1 - Abs(2 * l - 1)) * s
    x := c * (1 - Abs(Mod(h / 60, 2) - 1))
    m := l - c / 2
    if (h >= 0 && h < 60)
        r := c, g := x, b := 0
    else if (h >= 60 && h < 120)
        r := x, g := c, b := 0
    else if (h >= 120 && h < 180)
        r := 0, g := c, b := x
    else if (h >= 180 && h < 240)
        r := 0, g := x, b := c
    else if (h >= 240 && h < 300)
        r := x, g := 0, b := c
    else
        r := c, g := 0, b := x
    return (Integer((r + m) * 255) << 16) | (Integer((g + m) * 255) << 8) | Integer((b + m) * 255)
}