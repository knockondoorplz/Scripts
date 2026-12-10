# Add-AppProfiles.ps1 (v4) - works in Windows PowerShell 5.1 AND PowerShell 7.
# Syncs Windows Terminal profiles from WebApps.txt (the list WebApps.ahk manages).
# Keep this file next to WebApps.ahk. Safe to re-run; backs up settings.json first.

$UseRealIcons = $true       # $false = emoji-only
$IconDir      = "$env:LOCALAPPDATA\AppProfileIcons"
$DataFile     = Join-Path $PSScriptRoot "WebApps.txt"

if (-not (Test-Path $DataFile)) { throw "No WebApps.txt next to this script - run WebApps.ahk once first." }

$apps = Get-Content $DataFile -Encoding UTF8 | Where-Object { $_.Trim() } | ForEach-Object {
  $p = $_ -split '\|'
  if ($p.Count -ge 3) {
    [pscustomobject]@{ Name = $p[0].Trim(); Url = $p[1].Trim(); Emoji = $(if ($p.Count -gt 3) { $p[3].Trim() } else { '' }) }
  }
}

$EdgePath = @(
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $EdgePath) { throw "Couldn't find msedge.exe" }

$candidates = @(
  "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
  "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json",
  "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
)
$settingsPath = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $settingsPath) { throw "Couldn't find Windows Terminal settings.json" }

Copy-Item $settingsPath "$settingsPath.bak-$(Get-Date -Format yyyyMMdd-HHmmss)"

$raw = [System.IO.File]::ReadAllText($settingsPath)
$raw = $raw -replace '(?m)^\s*//.*$', ''          # drop full-line // comments
$settings = $raw | ConvertFrom-Json

function Set-Prop($obj, [string]$name, $value) { $obj | Add-Member -NotePropertyName $name -NotePropertyValue $value -Force }

if ($settings.profiles -is [array]) { throw "Old-style settings.json (profiles is a plain array). Open Terminal Settings once so it upgrades the file, then re-run." }
if (-not $settings.profiles.list)   { Set-Prop $settings.profiles 'list' @() }

New-Item -ItemType Directory -Force -Path $IconDir | Out-Null

function New-StableGuid([string]$text) {
  $md5   = [System.Security.Cryptography.MD5]::Create()
  $bytes = $md5.ComputeHash([Text.Encoding]::UTF8.GetBytes("appprofile:$text"))
  "{$([guid]::new($bytes))}"
}
function Get-Launch([string]$url) { "cmd.exe /c start `"`" `"$EdgePath`" --app=$url" }

function Get-Icon($app) {
  if (-not $UseRealIcons) { return $app.Emoji }
  $png    = Join-Path $IconDir "$($app.Name -replace '\s','').png"
  $domain = ([uri]$app.Url).Host
  try {
    if (-not (Test-Path $png)) {
      Invoke-WebRequest "https://www.google.com/s2/favicons?domain=$domain&sz=128" -OutFile $png -UseBasicParsing -ErrorAction Stop
    }
    return $png
  } catch { Write-Warning "No icon for $($app.Name); using emoji"; return $app.Emoji }
}

foreach ($app in $apps) {
  $guid    = New-StableGuid $app.Name
  $display = ("$($app.Emoji) $($app.Name)").Trim()
  $launch  = Get-Launch $app.Url
  $icon    = Get-Icon $app
  $found   = $settings.profiles.list | Where-Object { $_.guid -eq $guid } | Select-Object -First 1

  if ($found) {
    Set-Prop $found 'name' $display
    Set-Prop $found 'commandline' $launch
    Set-Prop $found 'icon' $icon
    Write-Host "Updated $display"
  } else {
    $settings.profiles.list += [pscustomobject]@{
      guid        = $guid
      name        = $display
      commandline = $launch
      icon        = $icon
      closeOnExit = "always"
      hidden      = $false
    }
    Write-Host "Added   $display"
  }
}

$json = $settings | ConvertTo-Json -Depth 100
[System.IO.File]::WriteAllText($settingsPath, $json, (New-Object System.Text.UTF8Encoding $false))
Write-Host "`nDone. Profiles removed from WebApps.txt are NOT deleted here - use ProfileCleaner.ahk for that."