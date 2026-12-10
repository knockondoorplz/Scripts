param(
    [string]$MasterMusicDir = "C:\Users\brigi\Music\μюζικ",
    [string]$LogPath = "C:\Users\brigi\Music\μюζικ\GenreFolderCleanup_DryRun.txt",
    [bool]$DryRun = $false
)

# Only subfolder names matching these exact genre/album names (at <Root>\<Artist>\<Subfolder>) are eligible
$TargetSubfolders = @(
    "Death",
    "DeathHouse",
    "DeathnBass",
    "Deathstep",
    "Deathstep - Electro",
    "Deathstep - Metalstep",
    "Deathstep - Robostep",
    "Deathstep - Tearout",
    "Deathstep - Trap",
    "DeathTempo",
    "DeathTrance",
    "Doom Eternal",
    "Dubstep",
    "House",
    "Melodic Dubstep",
    "Melodic Dubstep - Deathstep",
    "Metal",
    "Metal - Deathstep",
    "Metalstep",
    "Robodeath",
    "Robostep",
    "Robostep - Deathstep",
    "Synthwave",
    "Synthwave - Robostep",
    "Tearout"
)

$targetSet = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
foreach ($t in $TargetSubfolders) { [void]$targetSet.Add($t) }

$log = @()
$log += "=== GENRE SUBFOLDER CLEANUP (DryRun: $DryRun) ==="
$log += "Root: $MasterMusicDir"
$log += ""

if (-not (Test-Path $MasterMusicDir)) {
    throw "MasterMusicDir not found: $MasterMusicDir"
}

$matchedDirs = [System.Collections.Generic.List[System.IO.DirectoryInfo]]::new()

# Level 1: Artist/top-level folders directly inside MasterMusicDir
$level1Dirs = Get-ChildItem -Path $MasterMusicDir -Directory -ErrorAction SilentlyContinue
foreach ($l1 in $level1Dirs) {
    # Level 2: Immediate subfolders inside each L1 folder ONLY (never deeper)
    $level2Dirs = Get-ChildItem -Path $l1.FullName -Directory -ErrorAction SilentlyContinue
    foreach ($l2 in $level2Dirs) {
        if ($targetSet.Contains($l2.Name)) {
            $matchedDirs.Add($l2)
        }
    }
}

$log += "Matched folders count: $($matchedDirs.Count)"
foreach ($d in $matchedDirs) {
    $fileCount = (Get-ChildItem -Path $d.FullName -File -Recurse -ErrorAction SilentlyContinue).Count
    $log += "[CANDIDATE] $($d.FullName)  (Files inside: $fileCount)"

    if (-not $DryRun) {
        Remove-Item -Path $d.FullName -Recurse -Force
        $log += "  -> REMOVED"
    }
}

$log | Out-File -FilePath $LogPath -Encoding UTF8
Write-Host "Done. Found $($matchedDirs.Count) matching subfolders. Log saved to: $LogPath" -ForegroundColor Cyan