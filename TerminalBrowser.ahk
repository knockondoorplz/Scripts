#Requires AutoHotkey v2.0
#SingleInstance Force

; TerminalBrowser.ahk (v2) - hotkeys that open Windows Terminal profiles.
; Website launchers (zclaude, zgemini...) live in WebApps.ahk.

#!c::Run('wt -p "ChatGPT (Window)"')   ; Win+Alt+C
>^>!n::Run('wt -p "iCloud Notes"')     ; RCtrl+RAlt+N
>^>!i::Run('wt -p "iCloud Photos"')     ; RCtrl+RAlt+I