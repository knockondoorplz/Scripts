#Requires AutoHotkey v2.0
#SingleInstance Force

; ==============================================================================
; WINDOW LOCKING & SIDE-BY-SIDE TILING
; ==============================================================================

global LockedWindows := Map()

; Ctrl + Win + Shift + K -> Lock / Unlock Active Window from tiling
^#+k:: {
    hwnd := WinExist("A")
    if !hwnd
        return

    if LockedWindows.Has(hwnd) {
        LockedWindows.Delete(hwnd)
        title := WinGetTitle(hwnd)
        ToolTip("UNLOCKED Window:`n" . (title ? title : "HWND " . hwnd))
    } else {
        LockedWindows[hwnd] := true
        title := WinGetTitle(hwnd)
        ToolTip("LOCKED Window (Will stay in place):`n" . (title ? title : "HWND " . hwnd))
    }
    SetTimer(() => ToolTip(), -2000)
}

; Ctrl + Win + Shift + S -> Tile all UNLOCKED windows side-by-side
^#+s:: {
    winList := WinGetList()
    tileList := []

    for hwnd in winList {
        ; Skip locked windows
        if LockedWindows.Has(hwnd)
            continue

        ; Skip hidden or minimized windows
        if !DllCall("user32\IsWindowVisible", "Ptr", hwnd) || DllCall("user32\IsIconic", "Ptr", hwnd)
            continue

        cls := WinGetClass(hwnd)
        exStyle := WinGetExStyle(hwnd)

        ; Skip system background elements, Taskbar, toolbars, and AHK GUIs
        if (cls == "Progman" || cls == "WorkerW" || cls == "Shell_TrayWnd" || cls == "AutoHotkeyGUI")
            continue

        ; Skip tool windows
        if (exStyle & 0x80) ; WS_EX_TOOLWINDOW
            continue

        title := WinGetTitle(hwnd)
        if (title == "")
            continue

        tileList.Push(hwnd)
    }

    if (tileList.Length == 0) {
        ToolTip("No unlocked windows to tile!")
        SetTimer(() => ToolTip(), -1500)
        return
    }

    ; Pack the unlocked HWNDs into a C-array buffer for TileWindows API
    buf := Buffer(tileList.Length * A_PtrSize)
    for idx, hwnd in tileList {
        NumPut("Ptr", hwnd, buf, (idx - 1) * A_PtrSize)
    }

    ; TileWindows(hwndParent=0, wHow=0 [VERTICAL], lpRect=0, cKids=count, lpKids=buf)
    DllCall("user32\TileWindows", "Ptr", 0, "UInt", 0, "Ptr", 0, "UInt", tileList.Length, "Ptr", buf)

    ToolTip("Tiled " . tileList.Length . " unlocked windows side-by-side!")
    SetTimer(() => ToolTip(), -1500)
}