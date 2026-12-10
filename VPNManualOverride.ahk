#Requires AutoHotkey v2

^!v::
{
    RunWait('taskkill /F /IM ProtonVPN.exe', , 'Hide')
    RunWait('taskkill /F /IM wireguard.exe', , 'Hide')
}