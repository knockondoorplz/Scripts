#Requires AutoHotkey v2.0
#SingleInstance Force

global LastValidHwnd := 0
global LastUserActionTime := A_TickCount
global IsGuarding := true

; 1. Track User Intentxex (Keyboard)
global KeyHook := InputHook("V L0")
KeyHook.OnKeyDown := OnUserType
KeyHook.Start()

OnUserType(ih, vk, sc) {
    global LastUserActionTime
    LastUserActionTime := A_TickCount
}

; 2. Track User Intent (Mouse Clicks)
~*LButton::
~*RButton::
~*MButton:: {
    global LastUserActionTime
    LastUserActionTime := A_TickCount
}

; 3. OS-Level Focus Monitor (Replaces the buggy 80ms timer)
global hHook := DllCall("SetWinEventHook"
    , "UInt", 3 ; EVENT_SYSTEM_FOREGROUND
    , "UInt", 3
    , "Ptr", 0
    , "Ptr", CallbackCreate(OnFocusChanged)
    , "UInt", 0
    , "UInt", 0
    , "UInt", 0
    , "Ptr")

OnFocusChanged(hWinEventHook, event, hwnd, idObject, idChild, idEventThread, dwmsEventTime) {
    global LastValidHwnd, LastUserActionTime, IsGuarding

    ; If left mouse button is actively held down (selecting/dragging text), ALLOW the focus
    if GetKeyState("LButton", "P") {
        LastValidHwnd := hwnd
        return
    }

    if (!IsGuarding || hwnd == 0)
        return

    try {
        cls := WinGetClass(hwnd)
        
        ; Ignore background system popups
        if (cls == "AutoHotkeyGUI" || cls == "#32768" || cls == "tooltips_class32" || cls == "Shell_TrayWnd")
            return

        ; If Jason typed, clicked, or used a hotkey modifier in the last 1500ms, ALLOW the switch.
        if (A_TickCount - LastUserActionTime < 2500 || GetKeyState("Alt", "P") || GetKeyState("Ctrl", "P") || GetKeyState("LWin", "P") || GetKeyState("RWin", "P")) {
            LastValidHwnd := hwnd
            return
        }

        ; IF WE REACH HERE: A background app just stole focus without your permission!
        if (LastValidHwnd != 0 && WinExist(LastValidHwnd) && hwnd != LastValidHwnd) {
            
            stealerExe := WinGetProcessName(hwnd)
            stealerTitle := WinGetTitle(hwnd)
            
            ; Snap focus immediately back to where you were
            WinActivate(LastValidHwnd)
            
            ; Log the culprit safely
            LogPath := A_ScriptDir . "\FocusStealLog.txt"
            timestamp := FormatTime(, "yyyy-MM-dd HH:mm:ss")
            FileAppend("[" . timestamp . "] BLOCKED: " . stealerExe . " (" . stealerTitle . ")`n", LogPath)
            
            ToolTip("BLOCKED FOCUS STEAL:`n" . stealerExe)
            SetTimer(() => ToolTip(), -2500)
        }
    }
}

; Clean up the OS hook when script closes
OnExit((*) => DllCall("UnhookWinEvent", "Ptr", hHook))

; Toggle Hotkey: Right-Ctrl + Right-Alt + V
>^>!v:: {
    global IsGuarding
    IsGuarding := !IsGuarding
    ToolTip("FocusGuard v6 is " . (IsGuarding ? "ENABLED" : "DISABLED"))
    SetTimer(() => ToolTip(), -2000)
}