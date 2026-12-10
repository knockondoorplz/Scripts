#Requires AutoHotkey v1.1.33+
#NoEnv
#SingleInstance Force
SendMode Input
SetWorkingDir %A_ScriptDir%
SetBatchLines, -1

; ── APPEARANCE SETTINGS ────────────────────────────────
global LG_Font := "Herdrock"
global LG_Opacity := 210

; ── APPLICATION STATE ──────────────────────────────────
global LG := {busy: false, hwnd: 0, process: 0, base: "", log: "", last: "", finished: false}

OnExit, LG_Exit
return

; ── HOTKEYS ────────────────────────────────────────────
#!y::LG_Start("audio")
#!v::LG_Start("video")

LG_Start(kind) {
    global LG
    if (LG.busy) {
        Gui, Glass:Show
        return
    }
    url := Trim(Clipboard, " `t`r`n")
    ; A single HTTP(S) URL only: never execute clipboard text as shell code.
    if (!RegExMatch(url, "i)^https?://[^\s""<>]+$")) {
        MsgBox, 48, Clipboard URL, Copy a single HTTP or HTTPS URL first.
        return
    }
    base := (kind = "audio") ? "C:\Users\brigi\Music\μюζικ" : "H:\Audiolibros"
    FileCreateDir, %base%
    if (ErrorLevel || !InStr(FileExist(base), "D")) {
        MsgBox, 16, Destination unavailable, % "Cannot create or access:`n" base
        return
    }
    exe := FileExist(A_ScriptDir "\yt-dlp.exe") ? A_ScriptDir "\yt-dlp.exe" : "yt-dlp.exe"
    ; No cmd.exe: percent signs and URL metacharacters are not shell-expanded.
    ; Ignore external yt-dlp configs so they cannot redirect output or sidecars.
    args := " --ignore-config --windows-filenames --newline --no-color --encoding utf-8 --progress"
    args .= " -P " LG_Q(base) " -P " LG_Q("temp:" base "\.yt-dlp-temp")
    if (kind = "audio") {
        template := "%(artist,uploader|Unknown artist)s - %(album,playlist_title,uploader|Singles)s\%(title)s.%(ext)s"
        args .= " -x --audio-format mp3 --embed-metadata"
    } else {
        template := "%(uploader,channel|Unknown channel)s\%(playlist,series|Unsorted)s\%(title)s.%(ext)s"
        args .= " -S " LG_Q("ext:mp4:m4a") " --remux-video mp4"
    }
    args .= " -o " LG_Q(template) " -- " LG_Q(url)
    LG.base := base
    LG.log := A_Temp "\liquid_ytdlp_" A_Now "_" A_TickCount ".log"
    LG.last := ""
    LG.finished := false
    LG.phase := 0
    LG_UI(kind, base)
    proc := LG_Launch(LG_Q(exe) args, LG.log)
    if (!proc) {
        LG.finished := true
        LG_Status("Could not start yt-dlp", "Check that yt-dlp.exe is installed and available on PATH.")
        GuiControl, Glass:, CloseText, CLOSE
        return
    }
    LG.process := proc
    LG.busy := true
    SetTimer, LG_Poll, 150
}

LG_UI(kind, base) {
    global LG
    global PhaseText, MainText, GlassProgress, DetailText, CloseText
    Gui, Glass:Destroy
    Gui, Glass:New, +AlwaysOnTop -Caption +ToolWindow +HwndhGlass
    LG.hwnd := hGlass
    Gui, Glass:Margin, 0, 0
    Gui, Glass:Color, 10182B
    asset := A_ScriptDir "\liquid-glass.png"
    if FileExist(asset)
        Gui, Glass:Add, Picture, x0 y0 w760 h460, %asset%
    Gui, Glass:Font, s9 cA9D7E6, %LG_Font%
    Gui, Glass:Add, Text, x50 y40 w610 h20 BackgroundTrans gLG_Drag, L I Q U I D   /   D O W N L O A D S
    Gui, Glass:Font, s23 w600 cF1F5FF, %LG_Font%
    title := (kind = "audio") ? "Music, captured." : "Video, collected."
    Gui, Glass:Add, Text, x48 y65 w630 h40 BackgroundTrans gLG_Drag, %title%
    Gui, Glass:Font, s9 w400 cB7C8E2, %LG_Font%
    Gui, Glass:Add, Text, x52 y158 w610 h20 BackgroundTrans vPhaseText, CONNECTING  /  PREPARING YOUR DOWNLOAD
    Gui, Glass:Font, s14 cF0F6FF, %LG_Font%
    Gui, Glass:Add, Text, x50 y187 w650 h31 BackgroundTrans vMainText, Warming up the pipeline...
    Gui, Glass:Add, Progress, x51 y233 w658 h9 -Theme c72EAF2 Background111A30 vGlassProgress Range0-100, 0
    Gui, Glass:Font, s9 cAFC4DA, %LG_Font%
    Gui, Glass:Add, Text, x51 y253 w650 h18 BackgroundTrans vDetailText, Download progress will appear here.
    Gui, Glass:Font, s8 c99B4CF, %LG_Font%
    Gui, Glass:Add, Text, x47 y303 w640 h16 BackgroundTrans, SAVING TO
    Gui, Glass:Font, s10 cE1ECFA, %LG_Font%
    Gui, Glass:Add, Text, x47 y321 w660 h22 BackgroundTrans, %base%
    Gui, Glass:Font, s10 cDCF9FF, %LG_Font%
    Gui, Glass:Add, Text, x31 y390 w170 h23 Center BackgroundTrans gLG_Open, OPEN FOLDER
    Gui, Glass:Font, s9 c9DB5D3, %LG_Font%
    Gui, Glass:Add, Text, x224 y390 w310 h24 Center BackgroundTrans, WIN + ALT + Y   /   WIN + ALT + V
    Gui, Glass:Font, s10 cF8E8FF, %LG_Font%
    Gui, Glass:Add, Text, x555 y390 w173 h23 Center BackgroundTrans gLG_Close vCloseText, HIDE
    Gui, Glass:Show, w760 h460 Center, Liquid Downloads
    WinSet, Region, 0-0 W760 H460 R66-66, ahk_id %hGlass%
    ; Subtle actual translucency. Set to 255 for completely opaque text/panel.
    WinSet, Transparent, %LG_Opacity%, ahk_id %hGlass%
}

LG_Poll:
    LG_Tick()
return

LG_Tick() {
    global LG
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
            GuiControl, Glass:, DetailText, % SubStr(line, 1, 115)
            if RegExMatch(line, "\[download\]\s+([0-9.]+)%", m) {
                GuiControl, Glass:, GlassProgress, % m1
                GuiControl, Glass:, MainText, % "Downloading  " m1 "%"
                GuiControl, Glass:, PhaseText, TRANSFERRING  /  YOUR LIBRARY IS GROWING
            } else if (InStr(line, "[ExtractAudio]") || InStr(line, "[VideoRemuxer]") || InStr(line, "[Metadata]")) {
                GuiControl, Glass:, MainText, Finishing your file...
                GuiControl, Glass:, PhaseText, PROCESSING  /  CONVERSION AND METADATA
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
    if (code = 0) {
        GuiControl, Glass:, GlassProgress, 100
        LG_Status("All yours.", "Download finished. Your files are in the destination above.")
        GuiControl, Glass:, PhaseText, COMPLETE  /  READY FOR YOUR NEXT DISCOVERY
        FileDelete, % LG.log
    } else {
        LG_Status("Something interrupted the download.", "The diagnostic log has been kept. Click VIEW LOG below.")
        GuiControl, Glass:, PhaseText, DOWNLOAD FAILED  /  NO FALSE SUCCESS MESSAGE
        GuiControl, Glass:, CloseText, VIEW LOG
        return
    }
    GuiControl, Glass:, CloseText, CLOSE
}

LG_Status(main, detail) {
    GuiControl, Glass:, MainText, %main%
    GuiControl, Glass:, DetailText, %detail%
}

; Direct Unicode process creation, with both stdout and stderr in one log.
LG_Launch(command, log) {
    saSize := (A_PtrSize = 8) ? 24 : 12
    VarSetCapacity(sa, saSize, 0)
    NumPut(saSize, sa, 0, "UInt")
    NumPut(1, sa, (A_PtrSize = 8) ? 16 : 8, "Int")
    hLog := DllCall("CreateFileW", "WStr", log, "UInt", 0x40000000, "UInt", 3, "Ptr", &sa, "UInt", 2, "UInt", 0x80, "Ptr", 0, "Ptr")
    if (hLog = -1)
        return 0
    hIn := DllCall("CreateFileW", "WStr", "NUL", "UInt", 0x80000000, "UInt", 3, "Ptr", &sa, "UInt", 3, "UInt", 0x80, "Ptr", 0, "Ptr")
    size := (A_PtrSize = 8) ? 104 : 68
    VarSetCapacity(si, size, 0)
    VarSetCapacity(pi, (A_PtrSize = 8) ? 24 : 16, 0)
    NumPut(size, si, 0, "UInt")
    NumPut(0x100, si, (A_PtrSize = 8) ? 60 : 44, "UInt")
    offset := (A_PtrSize = 8) ? 80 : 56
    NumPut(hIn, si, offset, "Ptr")
    NumPut(hLog, si, offset + A_PtrSize, "Ptr")
    NumPut(hLog, si, offset + 2*A_PtrSize, "Ptr")
    VarSetCapacity(buffer, (StrLen(command)+1)*2, 0)
    StrPut(command, &buffer, "UTF-16")
    ok := DllCall("CreateProcessW", "Ptr", 0, "Ptr", &buffer, "Ptr", 0, "Ptr", 0, "Int", 1, "UInt", 0x08000000, "Ptr", 0, "WStr", A_ScriptDir, "Ptr", &si, "Ptr", &pi)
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

LG_Drag:
    PostMessage, 0xA1, 2,,, % "ahk_id " LG.hwnd
return

LG_Open:
    Run, % "explorer.exe " LG_Q(LG.base)
return

LG_Close:
    if (LG.finished && FileExist(LG.log)) {
        Run, % "notepad.exe " LG_Q(LG.log)
        return
    }
    Gui, Glass:Hide
return

GlassGuiEscape:
GlassGuiClose:
    Gui, Glass:Hide
return

LG_Exit:
    ; Do not kill downloads on script reload/exit. Release our process handle only.
    if (LG.process)
        DllCall("CloseHandle", "Ptr", LG.process)
ExitApp
