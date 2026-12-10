#Requires AutoHotkey v2.0
#SingleInstance Force

; Shift+Alt+S: move everything selected in the active Explorer window to H:\Software
SOFTWARE_DIR := "H:\Software"

+!s:: {
    active := WinExist("A")
    paths := []

    ; Find the Explorer window that's currently active and grab its selection
    for win in ComObject("Shell.Application").Windows {
        try {
            if (win.HWND != active)
                continue
            for item in win.Document.SelectedItems
                paths.Push(item.Path)
            break
        }
    }

    if (paths.Length = 0) {
        ToolTip("Nothing selected (or not in an Explorer window)")
        SetTimer(() => ToolTip(), -1500)
        return
    }

    moved := 0
    failed := 0

    for path in paths {
        SplitPath(path, &name)
        dest := SOFTWARE_DIR "\" name
        try {
            if DirExist(path)
                DirMove(path, dest)
            else
                FileMove(path, dest)
            moved++
        } catch {
            failed++
        }
    }

    ToolTip("Moved " moved " item(s)" (failed ? ", " failed " failed" : ""))
    SetTimer(() => ToolTip(), -2000)
}