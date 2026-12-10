# VaultGuardv4.ps1 - Smart Movement & Truncation Guard
$VaultPath  = "H:\Jason's Files\!NTY1T10XYZ"
$ShadowPath = "$VaultPath\.vault_shadow"
$LogPath    = "$VaultPath\.trash\VaultGuard_Restores.log"

if (!(Test-Path $ShadowPath)) { New-Item -ItemType Directory -Force -Path $ShadowPath | Out-Null }
if (!(Test-Path (Split-Path $LogPath))) { New-Item -ItemType Directory -Force -Path (Split-Path $LogPath) | Out-Null }

Write-Host "VaultGuard v4 Active protecting: $VaultPath" -ForegroundColor Green

# Smart Mirror Function: Updates shadow only if file size is healthy (> 300 bytes or > 20% of prev size)
function Update-ShadowFile ($sourcePath) {
    if ($sourcePath -like "*\.git\*" -or $sourcePath -like "*\.trash\*" -or $sourcePath -like "*\.vault_shadow\*") { return }
    
    $file = Get-Item $sourcePath -ErrorAction SilentlyContinue
    if (-not $file) { return }

    $relPath = $sourcePath.Substring($VaultPath.Length).TrimStart('\')
    $dest = Join-Path $ShadowPath $relPath
    $destDir = Split-Path $dest -Parent

    # Check existing shadow size if present
    $shadowExist = Test-Path $dest
    $shadowSize = if ($shadowExist) { (Get-Item $dest).Length } else { 0 }

    # ONLY mirror if current file is healthy (> 300 bytes OR larger than shadow)
    if ($file.Length -gt 300 -or $file.Length -ge $shadowSize) {
        if (!(Test-Path $destDir)) { New-Item -ItemType Directory -Force -Path $destDir | Out-Null }
        Copy-Item -Path $sourcePath -Destination $dest -Force
    }
}

# Initial Full Shadow Population
Get-ChildItem -Path $VaultPath -Filter "*.md" -Recurse -ErrorAction SilentlyContinue | 
    Where-Object { $_.FullName -notmatch '\\(\.git|\.trash|\.vault_shadow)\\' } | 
    ForEach-Object { Update-ShadowFile $_.FullName }

# Setup FileSystemWatcher
$watcher = New-Object System.IO.FileSystemWatcher
$watcher.Path = $VaultPath
$watcher.Filter = "*.md"
$watcher.IncludeSubdirectories = $true
$watcher.EnableRaisingEvents = $true

# Track Renames / Moves so we don't accidentally restore moved files
$actionRename = {
    param($sender, $e)
    $oldRel = $e.OldFullPath.Substring($VaultPath.Length).TrimStart('\')
    $newRel = $e.FullPath.Substring($VaultPath.Length).TrimStart('\')
    
    $oldShadow = Join-Path $ShadowPath $oldRel
    $newShadow = Join-Path $ShadowPath $newRel

    if (Test-Path $oldShadow) {
        $newShadowDir = Split-Path $newShadow -Parent
        if (!(Test-Path $newShadowDir)) { New-Item -ItemType Directory -Force -Path $newShadowDir | Out-Null }
        Move-Item -Path $oldShadow -Destination $newShadow -Force
    }
}

# Core Restoration Guard
$actionChange = {
    param($sender, $e)
    $path = $e.FullPath
    if ($path -like "*\.git\*" -or $path -like "*\.trash\*" -or $path -like "*\.vault_shadow\*") { return }

    $relPath = $path.Substring($VaultPath.Length).TrimStart('\')
    $shadowFile = Join-Path $ShadowPath $relPath

    $currentExists = Test-Path $path
    $currentLength = if ($currentExists) { (Get-Item $path).Length } else { 0 }

    # Truncation / Disappearance Check (< 300 bytes or deleted)
    if (-not $currentExists -or $currentLength -lt 300) {
        if (Test-Path $shadowFile) {
            $shadowSize = (Get-Item $shadowFile).Length
            
            # If shadow file is also corrupted (< 300 bytes), skip it!
            if ($shadowSize -lt 300) { return }

            $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
            Add-Content -Path $LogPath -Value "[$timestamp] RESTORED: $relPath (Original: $currentLength B -> Restored: $shadowSize B)"

            $targetDir = Split-Path $path -Parent
            if (!(Test-Path $targetDir)) { New-Item -ItemType Directory -Force -Path $targetDir | Out-Null }

            Copy-Item -Path $shadowFile -Destination $path -Force

            Add-Type -AssemblyName System.Windows.Forms
            [System.Windows.Forms.MessageBox]::Show("VaultGuard prevented file loss/truncation:`n$relPath", "Vault Shield Active", 0, 48)
        }
    } else {
        # Valid edit -> Update Shadow
        Update-ShadowFile $path
    }
}

Register-ObjectEvent $watcher "Renamed" -Action $actionRename
Register-ObjectEvent $watcher "Changed" -Action $actionChange
Register-ObjectEvent $watcher "Deleted" -Action $actionChange

try {
    while ($true) { Start-Sleep -Seconds 2 }
} finally {
    Unregister-Event -SourceIdentifier *
}