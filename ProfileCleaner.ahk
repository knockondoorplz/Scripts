#Requires AutoHotkey v2.0
#SingleInstance Force

; ProfileCleaner.ahk - checkbox GUI to remove Windows Terminal profiles
; Needs PowerShell 7 (pwsh). Backs up settings.json before deleting anything.

:X*:zprofiles::ShowProfileCleaner()

if (A_LineFile = A_ScriptFullPath)
    ShowProfileCleaner()

ShowProfileCleaner(*) {
    helper := A_Temp "\wt_profile_helper.ps1"
    data   := A_Temp "\wt_profile_data.txt"
    WriteHelper(helper)

    if FileExist(data)
        FileDelete(data)
    RunWait('pwsh -NoProfile -ExecutionPolicy Bypass -File "' helper '" -Mode list -Data "' data '"', , "Hide")
    if !FileExist(data) {
        MsgBox("Couldn't read Windows Terminal settings.`nIs PowerShell 7 (pwsh) installed?", "Oops", 48)
        return
    }

    rows := []   ; each item: [guid, name, commandline]
    for line in StrSplit(FileRead(data, "UTF-8"), "`n", "`r") {
        if (line = "")
            continue
        p := StrSplit(line, "|", , 3)
        if (p.Length = 3)
            rows.Push(p)
    }

    g := Gui("+AlwaysOnTop", "Windows Terminal Profiles")
    g.SetFont("s10")
    g.Add("Text", , "Check the profiles you want to remove, then hit Delete:")
    lv := g.Add("ListView", "r14 w560 Checked", ["Profile", "Launches"])
    showAll := g.Add("Checkbox", , "Show everything (PowerShell, cmd, etc.)")
    btnDel := g.Add("Button", "Default w120", "Delete Checked")
    btnCancel := g.Add("Button", "x+10 w120", "Cancel")
    shown := []   ; guid for each visible row, same order as the ListView

    Fill(*) {
        lv.Delete()
        shown.Length := 0
        for r in rows {
            if (showAll.Value || InStr(r[3], "--app=")) {
                lv.Add(, r[2], r[3])
                shown.Push(r[1])
            }
        }
        lv.ModifyCol(1, 180)
        lv.ModifyCol(2, 360)
    }

    DoDelete(*) {
        guids := ""
        row := 0
        while (row := lv.GetNext(row, "Checked"))
            guids .= shown[row] "`n"
        if (guids = "") {
            MsgBox("Nothing checked.", "Hold up", 48)
            return
        }
        if (MsgBox("Delete the checked profiles?`n(settings.json gets backed up first)", "Confirm", "YesNo Icon?") != "Yes")
            return
        if FileExist(data)
            FileDelete(data)
        FileAppend(guids, data, "UTF-8")
        RunWait('pwsh -NoProfile -ExecutionPolicy Bypass -File "' helper '" -Mode delete -Data "' data '"', , "Hide")
        MsgBox("Done! Windows Terminal reloads on its own.", "Nice")
        g.Destroy()
    }

    showAll.OnEvent("Click", Fill)
    btnDel.OnEvent("Click", DoDelete)
    btnCancel.OnEvent("Click", (*) => g.Destroy())
    g.OnEvent("Close", (*) => g.Destroy())
    Fill()
    g.Show()
}

WriteHelper(path) {
    ps := "
    (
param([string]$Mode, [string]$Data)
$cands = @(($env:LOCALAPPDATA + '\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'), ($env:LOCALAPPDATA + '\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json'), ($env:LOCALAPPDATA + '\Microsoft\Windows Terminal\settings.json'))
$p = $cands | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $p) { exit 2 }
$s = Get-Content $p -Raw | ConvertFrom-Json -Depth 100
if ($Mode -eq 'list') {
  $s.profiles.list | ForEach-Object { ($_.guid, $_.name, $_.commandline) -join '|' } | Set-Content $Data -Encoding UTF8
}
elseif ($Mode -eq 'delete') {
  $kill = Get-Content $Data | Where-Object { $_ -ne '' }
  Copy-Item $p ($p + '.bak-' + (Get-Date -Format yyyyMMdd-HHmmss))
  $s.profiles.list = @($s.profiles.list | Where-Object { $kill -notcontains $_.guid })
  $s | ConvertTo-Json -Depth 100 | Set-Content $p -Encoding UTF8
}
    )"
    if FileExist(path)
        FileDelete(path)
    FileAppend(ps, path, "UTF-8")
}