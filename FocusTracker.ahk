#Requires AutoHotkey v2.0
#SingleInstance Force

LogPath := A_ScriptDir . "\FocusStealer_Log.txt"
FileAppend("=== Focus Tracker Started " . FormatTime(, "yyyy-MM-dd HH:mm:ss") . " ===`n", LogPath)

; Set up Windows OS WinEvent Hooks for Focus Changes
hHook1 := DllCall("SetWinEventHook", "UInt", 0x0003, "UInt", 0x0003, "Ptr", 0, "Ptr", CallbackCreate(OnWinEvent, "C"), "UInt", 0, "UInt", 0, "UInt", 0) ; EVENT_SYSTEM_FOREGROUND
hHook2 := DllCall("SetWinEventHook", "UInt", 0x8005, "UInt", 0x8005, "Ptr", 0, "Ptr", CallbackCreate(OnWinEvent, "C"), "UInt", 0, "UInt", 0, "UInt", 0) ; EVENT_OBJECT_FOCUS

OnWinEvent(hWinEventHook, event, hwnd, idObject, idChild, dwEventThread, dwmsEventTime) {
    if (hwnd == 0)
        return

    try {
        procPath := WinGetProcessPath("ahk_id " . hwnd)
        procName := WinGetProcessName("ahk_id " . hwnd)
        winTitle := WinGetTitle("ahk_id " . hwnd)
        winClass := WinGetClass("ahk_id " . hwnd)

        ; Ignore standard system actions and tooltips
        if (winClass == "tooltips_class32" || winClass == "AutoHotkeyGUI")
            return

        logLine := FormatTime(, "HH:mm:ss.fff") . " | Process: " . procName . " (PID: " . WinGetPID("ahk_id " . hwnd) . ") | Class: " . winClass . " | Title: " . (winTitle ? winTitle : "[No Title]") . " | Path: " . procPath . "`n"
        
        FileAppend(logLine, LogPath)
        ToolTip("Last Focus Event:`n" . procName . "`n" . winTitle)
        SetTimer(() => ToolTip(), -2000)
    }
}

OnExit((*) => (DllCall("UnhookWinEvent", "Ptr", hHook1), DllCall("UnhookWinEvent", "Ptr", hHook2)))

MsgBox("Focus Tracker running!`n`nType normally until a focus hijack occurs. The exact process path and PID will be logged to:`n" . LogPath, "Tracker Active")