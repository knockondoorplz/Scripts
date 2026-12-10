^#m::
for window in ComObjCreate("Shell.Application").Windows
{
    if (window.hwnd = WinActive("A"))
    {
        path := window.document.folder.self.path
        break
    }
}

Run powershell -NoProfile -Command "Get-ChildItem '%path%' -Recurse -Filter *mkv, *.mov, *.gif, *.m4a, *.mp4, *.mp3, *.txt, *.md, *.ico, *.html, *.css, *.js, *.ps1, *.ahk, *.py | Move-Item -Destination '%path%'"
return
