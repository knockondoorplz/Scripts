#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
SendMode Input
SetWorkingDir %A_ScriptDir%
SetBatchLines, -1
 
; Setting	Text
; HeadingText	Small “LIQUID / AUDIO” heading
; MainText	Large title or download percentage
; DetailText	Live output / scrolling information
; PathText	Destination folder
; ActionText	FOLDER / LOG
; DismissText	HIDE / CLOSE
; ""	Unnamed footer text: the preview shortcut
; global LG_TickerChars := 42

; ============================================================
; APPEARANCE — EDIT HERE
; ============================================================

; ── FONT SIZES ─────────────────────────────────────────
global LG_FontSizes := {"HeadingText": 8
    , "MainText": 14
    , "DetailText": 14
    , "PathText": 12
    , "ActionText": 12
    , "DismissText": 10 
    , "": 7}

; Vezla, Tiësto By Simón Barja Caride, Herdrock
global LG_Font       := "Tiësto By Simón Barja Caride"
global LG_TitleFont  := "Spacetron"

; 255 = opaque. Lower = more transparent, including the text.
global LG_Opacity    := 210

; 1.00 = 500 x 180
; 0.85 = 425 x 153
; 1.20 = 600 x 216
global LG_Scale      := 1.00

; Successful download: hide after this many milliseconds.
; Use 0 to leave the window open.
global LG_AutoHideMs := 4000

; Change to true to show the preview whenever the script starts.
global LG_PreviewOnStart := false

; ── LIVE OUTPUT MARQUEE ────────────────────────────────
global LG_TickerText := ""
global LG_TickerOffset := 0
global LG_TickerHold := 0

; Approximate number of characters visible at once.
; Lower this if you enlarge DetailText's font.
global LG_TickerChars := 42

; ============================================================
; DESTINATIONS
; ============================================================

global LG_Music := "C:\Users\brigi\Music\μюζικ"
global LG_Video := "H:\Audiolibros"

; ============================================================
; INTERNAL STATE
; ============================================================

global LG := {busy: false
    , preview: false
    , hwnd: 0
    , process: 0
    , bitmap: 0
    , base: ""
    , temp: ""
    , log: ""
    , last: ""
    , failed: false
    , finished: false
    , x: ""
    , y: ""}

global LG_Gdip := 0

; Initialize Windows GDI+.
VarSetCapacity(LG_GdipInput, A_PtrSize = 8 ? 24 : 16, 0)
NumPut(1, LG_GdipInput, 0, "UInt")

LG_GdipStatus := DllCall("gdiplus\GdiplusStartup"
    , "UPtrP", LG_Gdip
    , "Ptr", &LG_GdipInput
    , "Ptr", 0)

if (LG_GdipStatus != 0) {
    MsgBox, 16, Liquid Downloads, Windows GDI+ could not initialize.
    ExitApp
}

OnMessage(0x0201, "LG_MouseDown")
OnExit, LG_Exit

if (LG_PreviewOnStart)
    LG_Preview()

return


; ============================================================
; SHORTCUTS
; ============================================================

; Win + Alt + Y: audio
#!y::LG_Start("audio")

; Win + Alt + V: video
#!v::LG_Start("video")

; Win + Alt + U: UI preview, no download
#!u::LG_Preview()


; ============================================================
; PREVIEW
; ============================================================

LG_Preview() {
    global LG

    if (LG.busy) {
        Gui, Glass:Show, NoActivate
        return
    }

    if (LG.preview) {
        LG.preview := false
        Gui, Glass:Hide
        return
    }

    LG.preview := true
    LG.failed := false
    LG.finished := false

    LG_UI("LIQUID / PREVIEW", "Crystal clear.", "Preview — no download is running.")

    GuiControl, Glass:, GlassProgress, 64
    GuiControl, Glass:, DetailText, % "64%   /   typography, light and color"
    GuiControl, Glass:, PathText, Edit the appearance settings, save, and reload.
}


; ============================================================
; DOWNLOAD
; ============================================================

LG_Start(kind) {
    global LG, LG_Music, LG_Video

    if (LG.busy) {
        Gui, Glass:Show
        return
    }

    url := Trim(Clipboard, " `t`r`n")

    if (!RegExMatch(url, "i)^https?://[^\s""<>]+$")) {
        MsgBox, 48, Clipboard URL, Copy one HTTP or HTTPS URL first.
        return
    }

    base := kind = "audio" ? LG_Music : LG_Video

    FileCreateDir, %base%

    if (ErrorLevel || !InStr(FileExist(base), "D")) {
        MsgBox, 16, Destination unavailable, % "Cannot access:`n" base
        return
    }

    ; This is a CHILD of the destination, not a sibling.
    temp := base "\.yt-dlp-temp"

    exe := FileExist(A_ScriptDir "\yt-dlp.exe")
        ? A_ScriptDir "\yt-dlp.exe"
        : "yt-dlp.exe"

    args := " --ignore-config --windows-filenames"
    args .= " --newline --no-color --encoding utf-8 --progress"
    progressTemplate := "download:[download]     %(progress._percent_str)s"
    progressTemplate .= " | %(progress._speed_str)s"
    progressTemplate .= " | ETA %(progress._eta_str)s"
    progressTemplate .= " | %(info.title)s"

    args .= " --progress-template " LG_Q(progressTemplate)
    args .= " -P " LG_Q("home:" base)
    args .= " -P " LG_Q("temp:" temp)

    if (kind = "audio") {
        template := "%(artist,uploader|Unknown artist)s"
        template .= " - %(album,playlist_title,uploader|Singles)s"
        template .= "\%(title)s.%(ext)s"

        args .= " -x --audio-format mp3 --embed-metadata"

        heading := "LIQUID / AUDIO"
        title := "Music, captured."
    } else {
        template := "%(uploader,channel|Unknown channel)s"
        template .= "\%(playlist,series|Unsorted)s"
        template .= "\%(title)s.%(ext)s"

        args .= " -S " LG_Q("ext:mp4:m4a")
        args .= " --remux-video mp4"

        heading := "LIQUID / VIDEO"
        title := "Video, collected."
    }

    args .= " -o " LG_Q(template)
    args .= " -- " LG_Q(url)

    LG.preview := false
    LG.failed := false
    LG.finished := false
    LG.base := base
    LG.temp := temp
    LG.last := ""

    LG.log := A_Temp "\liquid_ytdlp_" A_Now "_" A_TickCount ".log"

    LG_UI(heading, title, "Connecting to the source...")
    GuiControl, Glass:, PathText, %base%

    proc := LG_Launch(LG_Q(exe) args, LG.log)

    if (!proc) {
        LG.failed := true
        LG.finished := true

        GuiControl, Glass:, MainText, Could not start yt-dlp.
        GuiControl, Glass:, DetailText, Check yt-dlp.exe and your PATH.
        GuiControl, Glass:, HeadingText, LIQUID / LAUNCH ERROR
        GuiControl, Glass:, ActionText, LOG

        return
    }

    LG.process := proc
    LG.busy := true

    SetTimer, LG_Poll, 150
}


; ============================================================
; COMPACT UI
; ============================================================

LG_UI(heading, title, detail) {
    global LG, LG_Opacity, LG_Scale
    global LG_Font, LG_TitleFont
    global LG_TickerText, LG_TickerOffset, LG_TickerHold
    global HeadingText, MainText, DetailText
    global PathText, GlassProgress, ActionText, DismissText

    SetTimer, LG_AutoHide, Off
    SetTimer, LG_Marquee, Off

    LG_TickerText := ""
    LG_TickerOffset := 0
    LG_TickerHold := 0

    ; Remember the current position before rebuilding.
    if (LG.hwnd && DllCall("IsWindow", "Ptr", LG.hwnd)) {
        id := LG.hwnd
        WinGetPos, px, py,,, ahk_id %id%
        LG.x := px
        LG.y := py
    }

    Gui, Glass:Destroy

    if (LG.bitmap) {
        DllCall("gdi32\DeleteObject", "Ptr", LG.bitmap)
        LG.bitmap := 0
    }

    w := Round(500 * LG_Scale)
    h := Round(180 * LG_Scale)

    ; -DPIScale keeps the artwork and controls aligned.
    Gui, Glass:New, +AlwaysOnTop -Caption +ToolWindow -DPIScale +HwndhGlass
    LG.hwnd := hGlass

    Gui, Glass:Margin, 0, 0
    Gui, Glass:Color, 0B1020

    LG.bitmap := LG_Background(w, h)

    if (LG.bitmap) {
        Gui, Glass:Add, Picture, % "x0 y0 w" w " h" h
            , % "HBITMAP:*" LG.bitmap
    }

    LG_AddText("HeadingText", heading, 22, 14, 405, 16
        , 8, "A6DCE8", false, false)

    LG_AddText("MainText", title, 21, 35, 457, 32
        , 20, "F1F5FF", true, false)

    LG_AddText("DetailText", detail, 23, 75, 452, 21
        , 9, "D4E5F3", false, false)

    pX := Round(23 * LG_Scale)
    pY := Round(105 * LG_Scale)
    pW := Round(454 * LG_Scale)
    pH := Max(3, Round(5 * LG_Scale))

    Gui, Glass:Add, Progress, % "x" pX " y" pY
        . " w" pW " h" pH
        . " -Theme c76F5EF Background18233A"
        . " vGlassProgress Range0-100", 0

    LG_AddText("PathText", "", 23, 119, 453, 17
        , 8, "A7BBD2", false, false)

    LG_AddText("ActionText", "FOLDER", 23, 151, 80, 20
        , 8, "A3F4F2", false, true, "LG_Action")

    LG_AddText("", "WIN + ALT + U  /  PREVIEW", 130, 152, 252, 18
        , 7, "8FA4BD", false, true)

    LG_AddText("DismissText", "HIDE", 407, 151, 70, 20
        , 8, "F4C4FF", false, true, "LG_Dismiss")

    if (LG.x = "" || LG.y = "") {
        Gui, Glass:Show, % "w" w " h" h " Center", Liquid Downloads
    } else {
        Gui, Glass:Show, % "x" LG.x " y" LG.y " w" w " h" h
            , Liquid Downloads
    }

    radius := Round(34 * LG_Scale)

    WinSet, Region, % "0-0 W" w " H" h " R" radius "-" radius
        , ahk_id %hGlass%

    WinSet, Transparent, %LG_Opacity%, ahk_id %hGlass%

    SetTimer, LG_Marquee, 90
}


LG_AddText(name, text, x, y, w, h, size, color
    , decorative := false, center := false, handler := "") {

    global LG_Scale, LG_Font, LG_TitleFont, LG_FontSizes

    ; GUI-associated variables must not be function locals.
    global HeadingText, MainText, DetailText
    global PathText, ActionText, DismissText

    font := decorative ? LG_TitleFont : LG_Font

    ; GUI font sizes are points; compensate for screen DPI because
    ; control geometry above uses explicit pixels.
    if (LG_FontSizes.HasKey(name))
    size := LG_FontSizes[name]

    points := Max(5, size * LG_Scale * 96 / A_ScreenDPI)

    Gui, Glass:Font, % "s" points " w400 c" color, %font%

    options := "x" Round(x * LG_Scale)
    options .= " y" Round(y * LG_Scale)
    options .= " w" Round(w * LG_Scale)
    options .= " h" Round(h * LG_Scale)
    options .= " BackgroundTrans"

    if (name != "")
        options .= " v" name

    if (center)
        options .= " Center"

    if (handler != "")
        options .= " g" handler

    Gui, Glass:Add, Text, %options%, %text%
}


; Drag anywhere except the two action controls.
LG_MouseDown(wParam, lParam, msg, hwnd) {
    global LG

    if (!LG.hwnd)
        return

    root := DllCall("GetAncestor", "Ptr", hwnd, "UInt", 2, "Ptr")

    if (root != LG.hwnd)
        return

    MouseGetPos,,,, underMouse, 2

    GuiControlGet, actionHwnd, Glass:Hwnd, ActionText
    GuiControlGet, dismissHwnd, Glass:Hwnd, DismissText

    if (underMouse = actionHwnd || underMouse = dismissHwnd)
        return

    PostMessage, 0xA1, 2,,, % "ahk_id " LG.hwnd
}


; ============================================================
; PROCESS MONITORING
; ============================================================

LG_Poll:
    LG_Tick()
return


LG_Tick() {
    global LG, LG_AutoHideMs

    if (!LG.busy)
        return

    f := FileOpen(LG.log, "r", "UTF-8")

    if IsObject(f) {
        text := f.Read()
        f.Close()

        lines := StrSplit(Trim(text, " `r`n"), "`n", "`r")
        line := lines[lines.Length()]

        if (line != "" && line != LG.last) {
            LG.last := line

            LG_SetTicker(line)

            if RegExMatch(line, "\[download\]\s+([0-9.]+)%", m) {
                GuiControl, Glass:, GlassProgress, % m1
                GuiControl, Glass:, MainText, % "Downloading  " m1 "%"
                GuiControl, Glass:, HeadingText, LIQUID / TRANSFERRING
            } else if (InStr(line, "[ExtractAudio]")
                || InStr(line, "[VideoRemuxer]")
                || InStr(line, "[Metadata]")
                || InStr(line, "[Merger]")) {

                GuiControl, Glass:, MainText, Finishing your file...
                GuiControl, Glass:, HeadingText, LIQUID / PROCESSING
            } else if (InStr(line, "[youtube]")
                || InStr(line, "[info]")) {

                GuiControl, Glass:, MainText, Preparing the stream...
            }
        }
    }

    code := 259

    if !DllCall("GetExitCodeProcess", "Ptr", LG.process, "UIntP", code)
        code := 1

    if (code = 259)
        return

    SetTimer, LG_Poll, Off

    DllCall("CloseHandle", "Ptr", LG.process)

    LG.process := 0
    LG.busy := false
    LG.finished := true

    SetTimer, LG_Marquee, Off

    if (code = 0) {
        LG.failed := false

        GuiControl, Glass:, GlassProgress, 100
        GuiControl, Glass:, HeadingText, LIQUID / COMPLETE
        GuiControl, Glass:, MainText, All yours.
        GuiControl, Glass:, DetailText, Download finished. Saved to your library.
        GuiControl, Glass:, DismissText, CLOSE

        FileDelete, % LG.log

        ; Only remove EMPTY temporary directories.
        ; Never recursively delete partially downloaded files.
        LG_RemoveEmptyDirs(LG.temp)

        if (LG_AutoHideMs > 0) {
            delay := -Max(250, LG_AutoHideMs)
            SetTimer, LG_AutoHide, %delay%
        }
    } else {
        LG.failed := true

        GuiControl, Glass:, HeadingText, LIQUID / DOWNLOAD ERROR
        GuiControl, Glass:, MainText, Download interrupted.
        GuiControl, Glass:, DetailText, Click LOG for diagnostics. Partial files are preserved.
        GuiControl, Glass:, ActionText, LOG
        GuiControl, Glass:, DismissText, CLOSE
    }
}


LG_AutoHide:
    if (!LG.busy && !LG.preview)
        Gui, Glass:Hide
return

LG_Marquee:
    LG_DrawTicker()
return

LG_Action:
    if (LG.preview) {
        Run, % "explorer.exe " LG_Q(A_ScriptDir)
    } else if (LG.failed && FileExist(LG.log)) {
        Run, % "notepad.exe " LG_Q(LG.log)
    } else if (LG.base != "") {
        Run, % "explorer.exe " LG_Q(LG.base)
    }
return


LG_Dismiss:
GlassGuiEscape:
GlassGuiClose:
    LG.preview := false
    Gui, Glass:Hide
return


LG_RemoveEmptyDirs(path) {
    if (!InStr(FileExist(path), "D"))
        return

    Loop, Files, % path "\*", D
        LG_RemoveEmptyDirs(A_LoopFileFullPath)

    ; No recursive flag: this fails safely if anything remains.
    FileRemoveDir, %path%
}

LG_SetTicker(text) {
    global LG_TickerText, LG_TickerOffset, LG_TickerHold
    global LG_TickerChars

    text := Trim(StrReplace(text, "`t", " "), " `r`n")

    if (text = "")
        return

    ; Keep the scroll position when rapidly changing progress
    ; percentages arrive, rather than restarting every update.
    if (LG_TickerText = "") {
        LG_TickerOffset := 0
        LG_TickerHold := 8
    }

    LG_TickerText := text

    if (StrLen(text) <= LG_TickerChars) {
        LG_TickerOffset := 0
        GuiControl, Glass:, DetailText, %text%
    } else {
        LG_TickerOffset := Mod(LG_TickerOffset, StrLen(text) + 8)
        LG_DrawTicker()
    }
}


LG_DrawTicker() {
    global LG_TickerText, LG_TickerOffset, LG_TickerHold
    global LG_TickerChars

    text := LG_TickerText

    if (text = "")
        return

    if (StrLen(text) <= LG_TickerChars) {
        GuiControl, Glass:, DetailText, %text%
        return
    }

    ; Repeat with a gap for a continuous marquee.
    ribbon := text "        "
    length := StrLen(ribbon)

    LG_TickerOffset := Mod(LG_TickerOffset, length)

    doubled := ribbon ribbon

    visible := SubStr(doubled, LG_TickerOffset + 1, LG_TickerChars)

    GuiControl, Glass:, DetailText, %visible%

    if (LG_TickerHold > 0)
        LG_TickerHold--
    else
        LG_TickerOffset := Mod(LG_TickerOffset + 1, length)
}

; ============================================================
; DIRECT PROCESS LAUNCH — NO CMD.EXE
; ============================================================

LG_Launch(command, log) {
    saSize := A_PtrSize = 8 ? 24 : 12

    VarSetCapacity(sa, saSize, 0)
    NumPut(saSize, sa, 0, "UInt")
    NumPut(1, sa, A_PtrSize = 8 ? 16 : 8, "Int")

    hLog := DllCall("CreateFileW"
        , "WStr", log
        , "UInt", 0x40000000
        , "UInt", 3
        , "Ptr", &sa
        , "UInt", 2
        , "UInt", 0x80
        , "Ptr", 0
        , "Ptr")

    if (hLog = -1)
        return 0

    hIn := DllCall("CreateFileW"
        , "WStr", "NUL"
        , "UInt", 0x80000000
        , "UInt", 3
        , "Ptr", &sa
        , "UInt", 3
        , "UInt", 0x80
        , "Ptr", 0
        , "Ptr")

    size := A_PtrSize = 8 ? 104 : 68

    VarSetCapacity(si, size, 0)
    VarSetCapacity(pi, A_PtrSize = 8 ? 24 : 16, 0)

    NumPut(size, si, 0, "UInt")
    NumPut(0x100, si, A_PtrSize = 8 ? 60 : 44, "UInt")

    offset := A_PtrSize = 8 ? 80 : 56

    NumPut(hIn, si, offset, "Ptr")
    NumPut(hLog, si, offset + A_PtrSize, "Ptr")
    NumPut(hLog, si, offset + 2 * A_PtrSize, "Ptr")

    VarSetCapacity(buffer, (StrLen(command) + 1) * 2, 0)
    StrPut(command, &buffer, "UTF-16")

    ok := DllCall("CreateProcessW"
        , "Ptr", 0
        , "Ptr", &buffer
        , "Ptr", 0
        , "Ptr", 0
        , "Int", 1
        , "UInt", 0x08000000
        , "Ptr", 0
        , "WStr", A_ScriptDir
        , "Ptr", &si
        , "Ptr", &pi)

    DllCall("CloseHandle", "Ptr", hLog)

    if (hIn != -1)
        DllCall("CloseHandle", "Ptr", hIn)

    if (!ok)
        return 0

    DllCall("CloseHandle", "Ptr", NumGet(pi, A_PtrSize, "Ptr"))

    return NumGet(pi, 0, "Ptr")
}


LG_Q(value) {
    return Chr(34) value Chr(34)
}


; ============================================================
; PROCEDURAL GLASS ARTWORK
; No external images. Drawn once whenever the UI is built.
; ============================================================

LG_Background(w, h) {
    bitmap := 0
    graphics := 0
    hBitmap := 0

    DllCall("gdiplus\GdipCreateBitmapFromScan0"
        , "Int", w
        , "Int", h
        , "Int", 0
        , "Int", 0x26200A
        , "Ptr", 0
        , "PtrP", bitmap)

    if (!bitmap)
        return 0

    DllCall("gdiplus\GdipGetImageGraphicsContext"
        , "Ptr", bitmap, "PtrP", graphics)

    DllCall("gdiplus\GdipSetSmoothingMode"
        , "Ptr", graphics, "Int", 4)

    DllCall("gdiplus\GdipGraphicsClear"
        , "Ptr", graphics, "UInt", 0xFF090E1B)

    DllCall("gdiplus\GdipScaleWorldTransform"
        , "Ptr", graphics
        , "Float", w / 500
        , "Float", h / 180
        , "Int", 0)

    ; Dark beveled shell.
    LG_Round(graphics, 2, 2, 496, 176, 20
        , 0xFF15263C, 0xFF291A3B, 20
        , 0xFF79A5BE, 1)

    LG_Round(graphics, 5, 5, 490, 170, 18
        , 0xFF101B2D, 0xFF100E20, 80
        , 0x668BAFCB, 0.7)

    ; Soft colored light pools.
    LG_Round(graphics, 9, 8, 210, 75, 30
        , 0x2700E8FF, 0x0000E8FF, 10)

    LG_Round(graphics, 281, 7, 209, 140, 35
        , 0x005E31CC, 0x385E31CC, 0)

    LG_Round(graphics, 325, 85, 165, 80, 30
        , 0x0038EDD8, 0x2538EDD8, 80)

    ; Prismatic light ribbons.
    ; Several transparent contours create the smoky layered edge.
    Loop, 6 {
        layer := A_Index
        alpha := 12 + layer * 5

        Loop, 105 {
            i := A_Index - 1
            x1 := 175 + i * 3
            x2 := x1 + 3

            y1 := 57 + Sin(i / 17 + layer * 0.20) * 19
                + layer * 2.0

            y2 := 57 + Sin((i + 1) / 17 + layer * 0.20) * 19
                + layer * 2.0

            color := LG_Rainbow(i / 104, alpha)

            LG_Line(graphics, x1, y1, x2, y2
                , color, 1.1)
        }
    }

    ; Crystal-facet lines at the right edge.
    LG_Line(graphics, 391, 8, 477, 45, 0x3356F4FF, 0.7)
    LG_Line(graphics, 477, 45, 447, 91, 0x446BBEFF, 0.7)
    LG_Line(graphics, 447, 91, 491, 122, 0x33E78AFF, 0.7)
    LG_Line(graphics, 391, 8, 447, 91, 0x228A9CFF, 0.7)
    LG_Line(graphics, 447, 91, 386, 119, 0x2278EBDD, 0.7)

    ; Glossy top reflection.
    LG_Round(graphics, 13, 8, 474, 35, 12
        , 0x16FFFFFF, 0x00FFFFFF, 90)

    ; Restrained separator above the footer.
    LG_Line(graphics, 22, 142, 478, 142, 0x265EBFCB, 0.7)

    ; Bright prism edge with a soft secondary contour.
    Loop, 154 {
        i := A_Index - 1
        x := 20 + i * 3

        LG_Line(graphics, x, 3, x + 3, 3
            , LG_Rainbow(i / 153, 220), 1.25)

        LG_Line(graphics, x, 175, x + 3, 175
            , LG_Rainbow(1 - i / 153, 95), 0.8)
    }

    ; Tiny reflected highlights.
    LG_Line(graphics, 20, 8, 158, 8, 0x99D8FFFF, 0.8)
    LG_Line(graphics, 13, 23, 13, 66, 0x6683F1FF, 0.8)
    LG_Line(graphics, 486, 111, 486, 151, 0x66DA9FFF, 0.8)

    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap"
        , "Ptr", bitmap
        , "PtrP", hBitmap
        , "UInt", 0xFF090E1B)

    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", graphics)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bitmap)

    return hBitmap
}


LG_Round(g, x, y, w, h, radius, c1, c2, angle
    , edge := 0, edgeWidth := 1) {

    path := 0
    brush := 0
    pen := 0
    d := radius * 2

    DllCall("gdiplus\GdipCreatePath", "Int", 0, "PtrP", path)

    DllCall("gdiplus\GdipAddPathArc"
        , "Ptr", path, "Float", x, "Float", y
        , "Float", d, "Float", d, "Float", 180, "Float", 90)

    DllCall("gdiplus\GdipAddPathArc"
        , "Ptr", path, "Float", x + w - d, "Float", y
        , "Float", d, "Float", d, "Float", 270, "Float", 90)

    DllCall("gdiplus\GdipAddPathArc"
        , "Ptr", path, "Float", x + w - d, "Float", y + h - d
        , "Float", d, "Float", d, "Float", 0, "Float", 90)

    DllCall("gdiplus\GdipAddPathArc"
        , "Ptr", path, "Float", x, "Float", y + h - d
        , "Float", d, "Float", d, "Float", 90, "Float", 90)

    DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)

    VarSetCapacity(rect, 16, 0)
    NumPut(x, rect, 0, "Float")
    NumPut(y, rect, 4, "Float")
    NumPut(w, rect, 8, "Float")
    NumPut(h, rect, 12, "Float")

    DllCall("gdiplus\GdipCreateLineBrushFromRectWithAngle"
        , "Ptr", &rect
        , "UInt", c1
        , "UInt", c2
        , "Float", angle
        , "Int", 1
        , "Int", 0
        , "PtrP", brush)

    if (brush) {
        DllCall("gdiplus\GdipFillPath"
            , "Ptr", g, "Ptr", brush, "Ptr", path)

        DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)
    }

    if (edge) {
        DllCall("gdiplus\GdipCreatePen1"
            , "UInt", edge
            , "Float", edgeWidth
            , "Int", 2
            , "PtrP", pen)

        DllCall("gdiplus\GdipDrawPath"
            , "Ptr", g, "Ptr", pen, "Ptr", path)

        DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    }

    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
}


LG_Line(g, x1, y1, x2, y2, color, width := 1) {
    pen := 0

    DllCall("gdiplus\GdipCreatePen1"
        , "UInt", color
        , "Float", width
        , "Int", 2
        , "PtrP", pen)

    DllCall("gdiplus\GdipDrawLine"
        , "Ptr", g
        , "Ptr", pen
        , "Float", x1
        , "Float", y1
        , "Float", x2
        , "Float", y2)

    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}


LG_Rainbow(t, alpha := 255) {
    ; Cyan -> blue -> violet -> pink -> warm pearl.
    r := Round(110 + 110 * Sin(t * 3.14159 - 1.0))
    g := Round(145 + 95 * Cos(t * 3.14159))
    b := Round(225 + 25 * Sin(t * 3.14159))

    r := Max(0, Min(255, r))
    g := Max(0, Min(255, g))
    b := Max(0, Min(255, b))

    return (alpha << 24) | (r << 16) | (g << 8) | b
}


; ============================================================
; EXIT
; ============================================================

LG_Exit:
    SetTimer, LG_Poll, Off
    SetTimer, LG_AutoHide, Off

    Gui, Glass:Destroy

    if (LG.bitmap)
        DllCall("gdi32\DeleteObject", "Ptr", LG.bitmap)

    ; Releasing our handle does not terminate yt-dlp.
    if (LG.process)
        DllCall("CloseHandle", "Ptr", LG.process)

    if (LG_Gdip)
        DllCall("gdiplus\GdiplusShutdown", "UPtr", LG_Gdip)

ExitApp