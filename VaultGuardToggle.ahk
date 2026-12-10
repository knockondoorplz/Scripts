#Requires AutoHotkey v2.0

>!v:: {
    psScript := "C:\Users\brigi\Documents\Jason\Scripts\VaultGuardv4.ps1"
    
    isGuardRunning := false
    for proc in ComObjGet("winmgmts:").ExecQuery("Select * from Win32_Process where Name='powershell.exe'") {
        try {
            if InStr(proc.CommandLine, "VaultGuard") {
                isGuardRunning := true
                proc.Terminate()
            }
        }
    }

    if (isGuardRunning) {
        ToolTip("VaultGuard: STOPPED")
    } else {
        ; Clean AHK v2 command invocation using raw double quotes
        Run('powershell.exe -NoLogo -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' . psScript . '"',, "Hide")
        ToolTip("VaultGuard: STARTED")
    }
    SetTimer(() => ToolTip(), -2500)
}