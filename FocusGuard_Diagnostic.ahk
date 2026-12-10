#Requires AutoHotkey v2.0
#SingleInstance Force

global LogPath := A_ScriptDir . "\FocusStealLog.txt"
FileAppend("=== FocusGuard Diagnostic Started: " . FormatTime(, "yyyy-MM-dd HH:mm:ss") . " ===`n", LogPath)

; Register OS-level WinEventHook for Event 3 (EVENT_SYSTEM_FOREGROUND)
global hHook := DllCall("SetWinEventHook"
    , "UInt", 3                    ; EVENT_SYSTEM_FOREGROUND
    , "UInt", 3
    , "Ptr", 0
    , "Ptr", CallbackCreate(OnForegroundChange, "Cdecl")
    , "UInt", 0
    , "UInt", 0
    , "UInt", 0, "Ptr")

OnForegroundChange(hWinEventHook, event, hwnd, idObject, idChild, idEventThread, dwmsEventTime) {
    if (hwnd == 0)
        return

    try {
        procName := WinGetProcessName(hwnd)
        procPath := WinGetProcessPath(hwnd)
        winTitle := WinGetTitle(hwnd)
        winClass := WinGetClass(hwnd)

        ; Filter out standard user typing targets to highlight unwanted background jumps
        timestamp := FormatTime(, "HH:mm:ss.fff")
        logLine := "[" . timestamp . "] HWND: " . hwnd . " | EXE: " . procName . " | Class: " . winClass . " | Title: " . (winTitle ? winTitle : "[NO TITLE]") . "`n"
        
        FileAppend(logLine, LogPath)
    } catch as Err {
        FileAppend("[" . FormatTime(, "HH:mm:ss") . "] UNKNOWN HWND (" . hwnd . ") Activated`n", LogPath)
    }
}

OnExit((*) => DllCall("UnhookWinEvent", "Ptr", hHook))

ToolTip("FocusGuard Diagnostic Active - Logging to FocusStealLog.txt")
SetTimer(() => ToolTip(), -3000)