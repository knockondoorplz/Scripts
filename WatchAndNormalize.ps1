param(
    [string]$RawDir         = "C:\Users\brigi\iCloudDrive\Downloads\Wallpapers\Raw",
    [string]$ClipsDir       = "C:\Users\brigi\iCloudDrive\Downloads\Wallpapers\Clips",
    [int]$Length            = 45,
    [int]$Width             = 1366,
    [int]$Height            = 768,
    [int]$Fps               = 30,
    [int]$Crf               = 20,
    [string]$PipeName       = "mpv-wallpaper",
    [int]$PollSeconds       = 120,
    [bool]$DeleteVerifiedRaw = $true,
    [switch]$VerifyOnly
)

if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) {
    Write-Error "ffmpeg not found on PATH."
    exit 1
}

New-Item -ItemType Directory -Force -Path $RawDir | Out-Null
New-Item -ItemType Directory -Force -Path $ClipsDir | Out-Null

$script:RawDir = $RawDir
$script:ClipsDir = $ClipsDir
$script:Length = $Length
$script:Width = $Width
$script:Height = $Height
$script:Fps = $Fps
$script:Crf = $Crf
$script:PipeName = $PipeName
$script:DeleteVerifiedRaw = $DeleteVerifiedRaw
$script:extensions = @(".mp4", ".mov", ".mkv", ".webm", ".gif", ".avi")
$script:LogPath = Join-Path $ClipsDir "normalize_log.txt"

function Write-NormalizeLog {
    param([string]$msg)
    $line = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - $msg"
    for ($attempt = 0; $attempt -lt 5; $attempt++) {
        try {
            Add-Content -Path $script:LogPath -Value $line -Encoding UTF8 -ErrorAction Stop
            return
        } catch {
            Start-Sleep -Milliseconds 200
        }
    }
    $fallback = Join-Path $env:TEMP "WatchAndNormalize_fallback.log"
    Add-Content -Path $fallback -Value "$line (primary log locked)" -Encoding UTF8 -ErrorAction SilentlyContinue
}

function Get-SafeOutputName {
    param($file)
    $base = [IO.Path]::GetFileNameWithoutExtension($file.Name)
    $safe = ($base -replace '[^\w\-]', '_')
    return "$safe.mp4"
}

function Invoke-VerifyIntegrity {
    $rawFiles = Get-ChildItem -Path $script:RawDir -File | Where-Object { $script:extensions -contains $_.Extension.ToLower() }
    $clipBaseNames = (Get-ChildItem -Path $script:ClipsDir -File -Filter "*.mp4") | ForEach-Object { [IO.Path]::GetFileNameWithoutExtension($_.Name) }

    $missing = @()
    foreach ($f in $rawFiles) {
        $expected = [IO.Path]::GetFileNameWithoutExtension((Get-SafeOutputName $f))
        if ($clipBaseNames -notcontains $expected) {
            $missing += $f.Name
        }
    }

    Write-Host ""
    Write-Host "=== Normalize Integrity Report ==="
    Write-Host "Raw files found:    $($rawFiles.Count)"
    Write-Host "Clips found:        $($clipBaseNames.Count)"
    if ($missing.Count -eq 0) {
        Write-Host "Status: OK - every Raw file has a matching normalized clip." -ForegroundColor Green
    } else {
        Write-Host "Status: $($missing.Count) file(s) missing a normalized clip:" -ForegroundColor Yellow
        $missing | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
        Write-Host "(Check normalize_log.txt in ClipsDir for ffmpeg errors on these.)"
    }
    Write-Host "==================================="
    Write-Host ""
    return $missing
}

if ($VerifyOnly) {
    Invoke-VerifyIntegrity | Out-Null
    exit 0
}

function Wait-ForFileReady {
    param($path, $maxTries = 40)
    $lastSize = -1
    $stableCount = 0
    for ($i = 0; $i -lt $maxTries; $i++) {
        try {
            $stream = [IO.File]::Open($path, 'Open', 'Read', 'None')
            $stream.Close()
            $size = (Get-Item -LiteralPath $path).Length
            if ($size -gt 0 -and $size -eq $lastSize) {
                $stableCount++
                if ($stableCount -ge 2) { return $true }
            } else {
                $stableCount = 0
            }
            $lastSize = $size
        } catch {
            $stableCount = 0
        }
        Start-Sleep -Milliseconds 800
    }
    return $false
}

function Normalize-Clip {
    param($file)

    $outName = Get-SafeOutputName $file
    $outPath = Join-Path $script:ClipsDir $outName

    if (Test-Path -LiteralPath $outPath) {
        $existingSize = (Get-Item -LiteralPath $outPath).Length
        if ($existingSize -gt 0 -and $script:DeleteVerifiedRaw -and (Test-Path -LiteralPath $file.FullName)) {
            Remove-Item -LiteralPath $file.FullName -Force -ErrorAction SilentlyContinue
            Write-NormalizeLog "CLEANED RAW (already verified in Clips): $($file.Name)"
        }
        return $null
    }

    if (-not (Wait-ForFileReady $file.FullName)) {
        Write-Warning "Timed out waiting for file to finish writing: $($file.Name)"
        Write-NormalizeLog "FAILED (timeout waiting for file to settle): $($file.Name)"
        return $null
    }

    Write-Host "Normalizing: $($file.Name) -> $outName"
    $vf = "scale=$($script:Width):$($script:Height):force_original_aspect_ratio=increase,crop=$($script:Width):$($script:Height),fps=$($script:Fps),format=yuv420p"

    $ffArgs = @(
        "-y",
        "-stream_loop", "-1",
        "-i", $file.FullName,
        "-t", "$($script:Length)",
        "-vf", $vf,
        "-an",
        "-c:v", "libx264",
        "-preset", "veryfast",
        "-crf", "$($script:Crf)",
        "-movflags", "+faststart",
        $outPath
    )

    $ffOut = & ffmpeg @ffArgs 2>&1
    $exitCode = $LASTEXITCODE

    $verified = ($exitCode -eq 0) -and (Test-Path -LiteralPath $outPath) -and ((Get-Item -LiteralPath $outPath).Length -gt 0)

    if (-not $verified) {
        if (Test-Path -LiteralPath $outPath) {
            Remove-Item -LiteralPath $outPath -Force -ErrorAction SilentlyContinue
        }
        $errTail = ($ffOut | Select-Object -Last 3) -join " | "
        Write-Warning "ffmpeg failed on $($file.Name) (exit $exitCode): $errTail"
        Write-NormalizeLog "FAILED (ffmpeg exit $exitCode): $($file.Name) -- $errTail"
        return $null
    }

    Write-NormalizeLog "OK: $($file.Name) -> $outName"

    if ($script:DeleteVerifiedRaw) {
        try {
            Remove-Item -LiteralPath $file.FullName -Force -ErrorAction Stop
            Write-NormalizeLog "DELETED RAW: $($file.Name)"
        } catch {
            Write-Warning "Normalized $($file.Name), but could not delete raw file: $($_.Exception.Message)"
            Write-NormalizeLog "WARN (kept raw after error): $($file.Name) -- $($_.Exception.Message)"
        }
    }

    return $outPath
}

function Notify-Mpv {
    param($clipPath)
    try {
        $pipe = New-Object System.IO.Pipes.NamedPipeClientStream(".", $script:PipeName, [System.IO.Pipes.PipeDirection]::Out)
        $pipe.Connect(500)
        $writer = New-Object System.IO.StreamWriter($pipe)
        $writer.AutoFlush = $true
        $escaped = $clipPath.Replace('\', '\\').Replace('"', '\"')
        $loadCmd = '{"command": ["loadfile", "' + $escaped + '", "append"]}'
        $shuffleCmd = '{"command": ["playlist-shuffle"]}'
        $writer.WriteLine($loadCmd)
        $writer.WriteLine($shuffleCmd)
        $writer.Close()
        $pipe.Close()
    } catch {
    }
}

function Invoke-CatchUpPass {
    Get-ChildItem -Path $script:RawDir -File | Where-Object { $script:extensions -contains $_.Extension.ToLower() } | ForEach-Object {
        $result = Normalize-Clip $_
        if ($result) { Notify-Mpv $result }
    }
}

Invoke-CatchUpPass

$watcher = New-Object System.IO.FileSystemWatcher
$watcher.Path = $script:RawDir
$watcher.IncludeSubdirectories = $false
$watcher.EnableRaisingEvents = $true

$action = {
    $path = $Event.SourceEventArgs.FullPath
    $ext = [IO.Path]::GetExtension($path).ToLower()
    if ($script:extensions -contains $ext) {
        $file = Get-Item -Path $path -ErrorAction SilentlyContinue
        if ($file) {
            $result = Normalize-Clip $file
            if ($result) { Notify-Mpv $result }
        }
    }
}

Register-ObjectEvent -InputObject $watcher -EventName Created -Action $action | Out-Null
Register-ObjectEvent -InputObject $watcher -EventName Renamed -Action $action | Out-Null

Write-Host "Watching $($script:RawDir) for new clips (live events + $PollSeconds sec backup poll)..."

while ($true) {
    Start-Sleep -Seconds $PollSeconds
    Invoke-CatchUpPass
}