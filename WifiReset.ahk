#Requires AutoHotkey v2

^!w::
{
    RunWait('netsh interface set interface "Wi‑Fi" admin=disabled', , 'Hide')
    Sleep 3000
    RunWait('netsh interface set interface "Wi‑Fi" admin=enabled', , 'Hide')
}