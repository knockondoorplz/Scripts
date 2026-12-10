#Requires AutoHotkey v2.0
#SingleInstance Force

^!a::OrganizeCurrentFolder()

OrganizeCurrentFolder() {
    dir := Explorer_GetPath()

    if (dir = "" || !DirExist(dir)) {
        MsgBox(
            "Open a filesystem folder in Explorer first.",
            "Artist Organizer"
        )
        return
    }

    ; Only these loose-file types are eligible.
    audioExtensions := Map(
        "mp3", true,
        "flac", true,
        "wav", true,
        "m4a", true,
        "aac", true,
        "ogg", true,
        "opus", true,
        "aif", true,
        "aiff", true,
        "wma", true
    )

    items := []

    ; Immediate children only. Never scan inside artist folders.
    loop files dir "\*", "FD" {
        isFolder := InStr(A_LoopFileAttrib, "D") != 0

        if !isFolder {
            SplitPath(A_LoopFileName, , , &ext)
            if !audioExtensions.Has(StrLower(ext))
                continue
        }

        items.Push({
            name: A_LoopFileName,
            isFolder: isFolder
        })
    }

    jobs := []
    skipped := 0
    existing := 0

    for item in items {
        if item.isFolder {
            parseName := item.name
        } else {
            SplitPath(item.name, , , , &parseName)
        }

        artist := FirstArtist(parseName)

        if (artist = "") {
            skipped++
            continue
        }

        source := dir "\" item.name
        artistDir := dir "\" artist
        destination := artistDir "\" item.name

        if FileExist(destination) {
            existing++
            continue
        }

        jobs.Push({
            source: source,
            artistDir: artistDir,
            destination: destination,
            name: item.name,
            isFolder: item.isFolder
        })
    }

    if !jobs.Length {
        MsgBox(
            "Nothing to move."
            "`n`nNo usable artist: " skipped
            "`nDestination already exists: " existing,
            "Artist Organizer"
        )
        return
    }

    answer := MsgBox(
        "Organize " jobs.Length " item(s) in:"
        "`n" dir
        "`n`nOriginal filenames and folder names will be preserved."
        "`nMetadata will not be used."
        "`nExisting destination items will not be overwritten."
        "`n`nContinue?",
        "Artist Organizer",
        "YesNo"
    )

    if (answer != "Yes")
        return

    moved := 0
    errors := []

    for job in jobs {
        try {
            ; Check again in case the destination changed.
            if FileExist(job.destination) {
                existing++
                continue
            }

            if !DirExist(job.artistDir)
                DirCreate(job.artistDir)

            if job.isFolder
                DirMove(job.source, job.destination, 0)
            else
                FileMove(job.source, job.destination, 0)

            moved++
        } catch as err {
            errors.Push(job.name "`n" err.Message)
        }
    }

    summary := (
        moved " item(s) organized."
        "`n" skipped " skipped (no usable artist)."
        "`n" existing " skipped (destination exists)."
        "`n" errors.Length " failed."
    )

    for entry in errors
        summary .= "`n`n" entry

    MsgBox(summary, "Artist Organizer")
}

FirstArtist(name) {
    cleaned := CleanParsingName(name)

    ; Require Artist - Title after removing prefixes.
    separator := InStr(cleaned, " - ")
    if !separator
        return ""

    credits := Trim(SubStr(cleaned, 1, separator - 1))
    title := Trim(SubStr(cleaned, separator + 3))

    if (credits = "" || title = "")
        return ""

    ; Keep the first comma-separated artist.
    comma := InStr(credits, ",")
    if comma
        credits := Trim(SubStr(credits, 1, comma - 1))

    ; Reject unusable Windows folder names instead of guessing.
    if (credits = "" || credits = "." || credits = "..")
        return ""

    if RegExMatch(credits, '[<>:"/\\|?*\x00-\x1F]')
        return ""

    if RegExMatch(credits, "[ .]$")
        return ""

    if RegExMatch(
        credits,
        "i)^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)"
    )
        return ""

    return credits
}

CleanParsingName(name) {
    cleaned := Trim(name)

    ; Repeat so either prefix order is supported:
    ; 01 - [Electronic] - Artist - Song
    ; [Electronic] - 01 - Artist - Song
    loop {
        previous := cleaned

        ; Examples: 01 - Artist, 01. Artist
        ; Does not strip "12th Planet" or "1788-L".
        cleaned := RegExReplace(
            cleaned,
            "^\d{1,3}(?:\s+-\s+|\.\s+)",
            ""
        )

        ; Only explicitly recognized bracketed labels.
        cleaned := RegExReplace(
            cleaned,
            "i)^\[Electronic\]\s*-\s*",
            ""
        )

        cleaned := Trim(cleaned)

        if (cleaned = previous)
            break
    }

    return cleaned
}

Explorer_GetPath() {
    hwnd := WinExist("ahk_class CabinetWClass")
    if !hwnd
        return ""

    for window in ComObject("Shell.Application").Windows {
        try {
            if (window.hwnd = hwnd) {
                p := window.Document.Folder.Self.Path
                return DirExist(p) ? p : ""
            }
        }
    }
    return ""
}