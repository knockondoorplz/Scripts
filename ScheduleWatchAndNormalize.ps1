$ScriptPath = "C:\Users\brigi\Documents\Jason\Scripts\WatchAndNormalize.ps1"
$Action     = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$ScriptPath`""
$Delay      = New-TimeSpan -Minutes 5
$Trigger    = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$Trigger.Delay = "PT5M"
$Settings   = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero)

Register-ScheduledTask -TaskName "WatchAndNormalize" -Action $Action -Trigger $Trigger -Settings $Settings -Force