#Requires AutoHotkey v2.0

+!g:: {
    psScript := "C:\Users\brigi\iCloudDrive\Downloads\Wallpapers\Clips\WatchAndNormalize.ps1"

    Run('powershell.exe -NoLogo -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' . psScript . '"',, "Hide")

    ToolTip("Normalization: STARTED")
}

SetTimer(() => ToolTip(), -2500)