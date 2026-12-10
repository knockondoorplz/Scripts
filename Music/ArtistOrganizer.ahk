#Requires AutoHotkey v2.0
#SingleInstance Force

; Press Ctrl+Alt+A while a File Explorer window is active.
^!a::OrganizeCurrentFolder()

OrganizeCurrentFolder() {
    dir := Explorer_GetPath()

    if (dir = "" || !DirExist(dir)) {
        MsgBox(
            "Open a filesystem folder in File Explorer first, then press the hotkey.",
            "Artist Organizer"
        )
        return
    }

    ; Collect names before changing the directory.
    folders := []
    loop files dir "\*", "D"
        folders.Push(A_LoopFileName)

    moved := 0
    skipped := 0
    existing := 0
    errors := []

    for name in folders {
        artist := FirstArtist(name)

        if (artist = "") {
            skipped++
            continue
        }

        source := dir "\" name
        artistDir := dir "\" artist
        destination := artistDir "\" name

        ; Do not overwrite or merge an existing release folder.
        if FileExist(destination) {
            existing++
            continue
        }

        try {
            if !DirExist(artistDir)
                DirCreate(artistDir)

            ; Destination includes BOTH the artist and release names.
            DirMove(source, destination, 0)
            moved++
        } catch as err {
            errors.Push(
                "Folder: " name
                "`nDestination: " destination
                "`nError: " err.Message
            )
        }
    }

    summary := (
        moved " folder(s) organized."
        "`n" skipped " skipped (no artist pattern)."
        "`n" existing " skipped (destination already exists)."
        "`n" errors.Length " failed."
    )

    if errors.Length {
        details := ""
        for entry in errors
            details .= "`n`n" entry

        MsgBox(summary details, "Artist Organizer")
    } else {
        MsgBox(summary, "Artist Organizer")
    }
}

FirstArtist(name) {
    ; Separate artist credits from the release title first.
    separator := InStr(name, " - ")

    if separator
        credits := SubStr(name, 1, separator - 1)
    else if InStr(name, ",")
        credits := name
    else
        return ""

    ; For multiple artists, keep the first credited artist.
    comma := InStr(credits, ",")
    if comma
        credits := SubStr(credits, 1, comma - 1)

    return Trim(credits)
}

Explorer_GetPath() {
    hwnd := WinExist("A")
    if !hwnd
        return ""

    for window in ComObject("Shell.Application").Windows {
        try {
            if (window.hwnd = hwnd)
                return window.Document.Folder.Self.Path
        }
    }

    return ""
}