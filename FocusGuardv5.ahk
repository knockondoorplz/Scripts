#Requires AutoHotkey v2.0
#SingleInstance Force

global TargetHwnd := 0
global LastUserActionTime := 0
global IsGuarding := true

; 1. Listen for global keyboard activity
global KeyHook := InputHook("V L0")
KeyHook.OnKeyDown := RecordUserActivity
KeyHook.Start()

RecordUserActivity(ih, vk, sc) {
    global TargetHwnd, LastUserActionTime, IsGuarding
    if (!IsGuarding)
        return

    ; Check if user is pressing Navigation or Modifier keys
    ; VK 18 = Alt, 17 = Ctrl, 91/92 = Win, 9 = Tab, 13 = Enter
    if (vk == 18 || vk == 17 || vk == 91 || vk == 92 || vk == 9 || vk == 13) {
        LastUserActionTime := A_TickCount ; Grant 1.5s grace window for intentional switches
        return
    }

    try {
        activeHwnd := WinGetID("A")
        activeClass := WinGetClass(activeHwnd)
        
        ; Do not target taskbars, menus, or AHK GUIs
        if (activeClass != "AutoHotkeyGUI" && activeClass != "#32768" && activeClass != "Shell_TrayWnd" && activeClass != "XamlExplorerHostIsland") {
            TargetHwnd := activeHwnd
        }
    }
}

; 2. Enforce Focus Integrity Every 80ms
SetTimer(EnforceFocusGuard, 80)

EnforceFocusGuard() {
    global TargetHwnd, LastUserActionTime, IsGuarding
    if (!IsGuarding || TargetHwnd == 0)
        return

    ; Grace period: If user pressed Alt/Ctrl/Win/Tab or clicked within the last 1500ms, allow focus changes
    if (A_TickCount - LastUserActionTime < 1500)
        return

    ; Check physical modifier key states (Hotkeys like #1-#9, !Tab, ^!v)
    if GetKeyState("Alt", "P") || GetKeyState("Ctrl", "P") || GetKeyState("LWin", "P") || GetKeyState("RWin", "P")
        return

    try {
        currentHwnd := WinGetID("A")
        if (currentHwnd == 0 || currentHwnd == TargetHwnd)
            return

        currentClass := WinGetClass(currentHwnd)

        ; Allow AHK GUIs, taskbars, tooltips, and Start Menu / Task View
        if (currentClass == "AutoHotkeyGUI" || currentClass == "#32768" || currentClass == "Shell_TrayWnd" || currentClass == "Windows.UI.Core.CoreWindow") {
            return
        }

        ; Unsanctioned focus steal detected! Snap back.
        if WinExist(TargetHwnd) {
            WinActivate(TargetHwnd)
            ToolTip("Focus Guard Shielded Focus!")
            SetTimer(() => ToolTip(), -1200)
        }
    }
}

; 3. Allow Physical Mouse Clicks to Update Target
~LButton::
~RButton:: {
    global TargetHwnd, LastUserActionTime
    LastUserActionTime := A_TickCount
    try {
        clickedHwnd := WinGetID("A")
        clickedClass := WinGetClass(clickedHwnd)
        if (clickedClass != "AutoHotkeyGUI" && clickedClass != "#32768" && clickedClass != "Shell_TrayWnd") {
            TargetHwnd := clickedHwnd
        }
    }
}

; Toggle Hotkey: Ctrl + Alt + F
>^>!v:: {
    global IsGuarding
    IsGuarding := !IsGuarding
    status := IsGuarding ? "ENABLED" : "DISABLED"
    ToolTip("FocusGuard v4 is " . status)
    SetTimer(() => ToolTip(), -2000)
}