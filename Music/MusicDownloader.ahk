#NoEnv
SendMode Input
SetWorkingDir %A_ScriptDir%

; Hotkey: Win+Alt+Y
#Requires AutoHotkey v1.1
#SingleInstance Force

; Hotkey: Win+Alt+Y (MP3 Downloader)
#!y::
    base := "C:\Users\brigi\Music\μюζικ"
    url := Clipboard

    if (url = "")
    {
        MsgBox, 48, Error, Clipboard is empty. Copy a YouTube URL first.
        return
    }

    url := Trim(url, "`r`n `t")
    tmpFile := A_Temp . "\ytdl_mp3_log.txt"
    FileDelete, %tmpFile%

    Gui, YTDL_MP3:New, +AlwaysOnTop +ToolWindow -MinimizeBox, Downloading Audio...
    Gui, YTDL_MP3:Font, s10, Segoe UI
    Gui, YTDL_MP3:Add, Text, w480 vStatusText, Initializing yt-dlp...
    Gui, YTDL_MP3:Show, AutoSize Center

   
    cmd := "cmd.exe /c yt-dlp -x --audio-format mp3 --embed-metadata --newline -o """ . base . "\%(artist|uploader)s - %(album|playlist_title|uploader)s\%(title)s.%(ext)s" . """ """ . url . """ > """ . tmpFile . """ 2>&1"

    Run, %cmd%, , Hide, pid

    file := ""
    while !file {
        file := FileOpen(tmpFile, "r", "UTF-8")
        Sleep, 100
    }

    while (YTDL_ProcessExist(pid) || !file.AtEOF)
    {
        if !file.AtEOF
        {
            line := file.ReadLine()
            line := Trim(line, "`r`n")
            if (line != "")
                GuiControl, YTDL_MP3:, StatusText, % line
        }
        else
            Sleep, 50
    }

    file.Close()
    FileDelete, %tmpFile%

    GuiControl, YTDL_MP3:, StatusText, Conversion Complete!
    Sleep, 1200
    Gui, YTDL_MP3:Destroy

    MsgBox, 64, Done, Audio downloaded to:`n%base%
return

; Hotkey: Ctrl+Alt+V (Video Downloader)
#!v::
    base := "H:\Audiolibros"
    url := Clipboard

    if (url = "")
    {
        MsgBox, 48, Error, Clipboard is empty. Copy a URL first.
        return
    }

    url := Trim(url, "`r`n `t")
    tmpFile := A_Temp . "\ytdl_video_log.txt"
    FileDelete, %tmpFile%

    ; Sleek marquee GUI
    Gui, YTDL_VID:New, +AlwaysOnTop +ToolWindow -MinimizeBox, Downloading Video...
    Gui, YTDL_VID:Font, s10, Segoe UI
    Gui, YTDL_VID:Add, Text, w480 vStatusText, Initializing yt-dlp...
    Gui, YTDL_VID:Show, AutoSize Center

    ; Output directly to Channel\Playlist\Title.ext (No 01 - index prefix!)
    cmd := "cmd.exe /c yt-dlp -S ""ext:mp4:m4a"" --remux-video mp4 --newline -o """ . base . "\%(uploader,channel)s\%(playlist,series)s\%(title)s.%(ext)s"" """ . url . """ > """ . tmpFile . """ 2>&1"

    ; Run 100% hidden natively
    Run, %cmd%, , Hide, pid

    ; Wait for log file creation
    file := ""
    while !file {
        file := FileOpen(tmpFile, "r", "UTF-8")
        Sleep, 100
    }
    ; Tail the log file live
    while (YTDL_ProcessExist(pid) || !file.AtEOF)
    {
        if !file.AtEOF
        {
            line := file.ReadLine()
            line := Trim(line, "`r`n")
            if (line != "")
                GuiControl, YTDL_VID:, StatusText, % line
        }
        else
            Sleep, 50
    }

    file.Close()
    FileDelete, %tmpFile%

    GuiControl, YTDL_VID:, StatusText, Download Complete!
    Sleep, 1200
    Gui, YTDL_VID:Destroy

    MsgBox, 64, Done, Video downloaded to:`n%base%
return

YTDL_ProcessExist(pid) {
    Process, Exist, %pid%
    return ErrorLevel
}