#Requires AutoHotkey v2.0
#SingleInstance Force

; Force screen coordinates for multi-monitor setups
CoordMode("Mouse", "Screen")

global InspectorActive := false
global hGui := ""

#!i:: {
    global InspectorActive, hGui
    if (InspectorActive) {
        SetTimer(WatchCursor, 0)
        if (hGui) {
            hGui.Destroy()
            hGui := ""
        }
        InspectorActive := false
        ToolTip("Inspector Disabled")
        SetTimer(() => ToolTip(), -1000)
    } else {
        CreateInspector()
        InspectorActive := true
    }
}

CreateInspector() {
    global hGui
    ; +E0x20 = Click-through, +AlwaysOnTop = Stay above windows, +ToolWindow = Hide taskbar icon
    hGui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20")
    hGui.BackColor := "121212"
    hGui.SetFont("s10", "Consolas")
    hGui.Add("Text", "vMyText w380 h65 c00FFFF", "Inspector Active...")
    
    ; Show GUI without stealing focus from active window
    hGui.Show("x0 y0 NoActivate")
    
    ; Apply 80% transparency (200 out of 255)
    WinSetTransparent(200, hGui.Hwnd)
    
    SetTimer(WatchCursor, 40)
}

WatchCursor() {
    global hGui
    if !hGui
        return

    MouseGetPos(&mX, &mY, &id, &ctrl)
    
    try {
        title := WinGetTitle("ahk_id " . id)
        class := WinGetClass("ahk_id " . id)
        proc  := WinGetProcessName("ahk_id " . id)
        
        hGui["MyText"].Value := "Title: " . title . "`nClass: " . class . "`nProc : " . proc
        
        ; Offset 25px down and right to avoid obscuring cursor target
        hGui.Move(mX + 25, mY + 25)
    }
}

^Esc::ExitApp