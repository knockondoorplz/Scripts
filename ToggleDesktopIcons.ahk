#Requires AutoHotkey v2.0
#SingleInstance Force

; Win + Shift + D toggles desktop icons.
#+d:: {
    hwnd := 0

    ; Explorer can host the desktop view under either class.
    for className in ["Progman", "WorkerW"] {
        try hwnd := ControlGetHwnd("SysListView321", "ahk_class " className)
        if hwnd
            break
    }

    if !hwnd {
        MsgBox "Couldn't find the desktop icon view. Restart Explorer and try again."
        return
    }

    if DllCall("IsWindowVisible", "Ptr", hwnd)
        WinHide("ahk_id " hwnd)
    else
        WinShow("ahk_id " hwnd)
}
