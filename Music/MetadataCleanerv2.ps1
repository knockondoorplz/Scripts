# Master Music Library Organizer & Metadata Cleaner (v6)
param(
    [string[]]$SourceDirs = @(
        "C:\Users\brigi\Music\μюζικ\Community Mix Promotions - Robodeath"
        # Add more source folders here, e.g.:
        # "C:\Users\brigi\Music\μюζικ\Some Other New Folder"
    ),
    [string]$MasterMusicDir = "C:\Users\brigi\Music\μюζικ",
    [string[]]$ExcludeBrackets = @("April Fool's!"),
    [bool]$DryRun = $true
)

$LogFile = "C:\Users\brigi\Music\μюζικ\MusicOrganizationLog_v6.txt"
$LogOutput = @()
$LogOutput += "=== MUSIC ORGANIZER v6 (DryRun: $DryRun) ==="
$LogOutput += "Master Dir: $MasterMusicDir"
$LogOutput += ""

$mp3Files = foreach ($src in $SourceDirs) {
    if (Test-Path $src) {
        Get-ChildItem -Path $src -Filter *.mp3 -File -Recurse
    } else {
        $LogOutput += "[WARN] SourceDir not found, skipped: $src"
    }
}

$existingFolderHits = [System.Collections.Generic.List[string]]::new()

foreach ($file in $mp3Files) {
    $fileName = $file.BaseName
    $parentFolderName = $file.Directory.Name

    # 1. Strip leading track numbers (e.g., "045 - " or "12. ")
    $workName = $fileName -replace '^\s*\d{1,3}(?:\s*-\s*|\.\s*)', ''

    # 2. Extract leading bracket tag (e.g., [Robodeath/Metalstep] or [Deathstep⧸Robostep])
    $genre = $parentFolderName
    $album = $parentFolderName

    if ($workName -match '^\s*\[([^\]]+)\]') {
        $rawBracket = $Matches[1].Trim()
        $isExcluded = $false
        foreach ($ex in $ExcludeBrackets) {
            if ($rawBracket -ieq $ex -or $rawBracket -like "*$ex*") {
                $isExcluded = $true
                break
            }
        }

        if (-not $isExcluded) {
            # Keep Album matching the bracketed tag (normalizing fullwidth slash to '/' if desired)
            $album = ($rawBracket -replace '⧸', '/').Trim()

            # Genre takes ONLY the first entry before slash/multigenre delimiter
            $firstGenre = ($album -split '[/|]')[0].Trim()
            if (-not [string]::IsNullOrWhiteSpace($firstGenre)) {
                $genre = $firstGenre
            }
        }

        # Strip leading bracket(s) and any trailing " - " right after the bracket
        $workName = $workName -replace '^\s*(?:\[[^\]]+\]\s*(?:-\s*)?)+', ''
    }

    # 3. Split Artist block vs Title on ' - ' (preserving hyphens inside names like D-Jahsta)
    if ($workName -match '^(.*?)\s+-\s+(.+)$') {
        $artistBlock = $Matches[1].Trim()
        $songTitle   = $Matches[2].Trim()
    } else {
        $artistBlock = "Unknown Artist"
        $songTitle   = $workName.Trim()
    }

    # 4. Split multi-artist list into Primary Artist + Contributing Artists
    $artistSeparators = '\s*,\s*|\s+&\s+|\s+[xX]\s+'
    $rawParts = $artistBlock -split $artistSeparators
    $artists = [System.Collections.Generic.List[string]]::new()
    foreach ($p in $rawParts) {
        $t = $p.Trim()
        if (-not [string]::IsNullOrWhiteSpace($t)) { $artists.Add($t) }
    }

    $primaryArtist = if ($artists.Count -gt 0) { $artists[0] } else { $artistBlock }
    $extraArtists  = [System.Collections.Generic.List[string]]::new()
    if ($artists.Count -gt 1) {
        for ($i = 1; $i -lt $artists.Count; $i++) {
            $extraArtists.Add($artists[$i])
        }
    }

    # 5. Add (ft. Artist1, Artist2) suffix to Title if extra artists exist and aren't already noted
    $finalTitle = $songTitle
    if ($extraArtists.Count -gt 0 -and $finalTitle -notmatch '\b(ft|feat)\b') {
        $ftList = $extraArtists -join ", "
        $finalTitle = "$songTitle (ft. $ftList)"
    }

    $contributingTag = if ($extraArtists.Count -gt 0) { $extraArtists -join ", " } else { "" }

    # Sanitize invalid Windows path chars only for folder/file names
    $safeArtist = ($primaryArtist -replace '[<>:"/\\|?*]', '_').Trim()
    $safeGenre  = ($genre -replace '[<>:"/\\|?*]', '_').Trim()
    $safeTitle  = ($finalTitle -replace '[<>:"/\\|?*]', '_').Trim()

    $artistFolder = Join-Path $MasterMusicDir $safeArtist
    $targetFolder = Join-Path $artistFolder $safeGenre
    $alreadyExists = Test-Path $targetFolder

    if ($alreadyExists) {
        $existingFolderHits.Add($targetFolder)
    }

    $LogOutput += "--------------------------------------------------"
    $LogOutput += "Source File:     $($file.FullName)"
    $LogOutput += "  -> Primary Artist: $primaryArtist"
    $LogOutput += "  -> Contributing:   $contributingTag"
    $LogOutput += "  -> Title:          $finalTitle"
    $LogOutput += "  -> Genre:          $genre"
    $LogOutput += "  -> Album:          $album"
    $LogOutput += "  -> Target Folder:  $targetFolder"
    if ($alreadyExists) {
        $LogOutput += "  -> [FAILSAFE ALERT] Target genre folder ALREADY EXISTS (possible missed folder from cleanup)!"
    }

    if (-not $DryRun) {
        if (-not $alreadyExists) {
            New-Item -ItemType Directory -Path $targetFolder -Force | Out-Null
        }

        $destPath = Join-Path $targetFolder "$safeArtist - $safeTitle.mp3"
        $tempPath = Join-Path $file.DirectoryName ("_tmp_" + [Guid]::NewGuid().ToString("N") + ".mp3")

        & ffmpeg -loglevel error -i "$($file.FullName)" `
            -metadata artist="$primaryArtist" `
            -metadata title="$finalTitle" `
            -metadata genre="$genre" `
            -metadata album="$album" `
            -metadata composer="$contributingTag" `
            -codec copy "$tempPath" -y

        if ($LASTEXITCODE -eq 0 -and (Test-Path $tempPath)) {
            Move-Item -Path $tempPath -Destination $destPath -Force
            if ($file.FullName -ne $destPath -and (Test-Path $file.FullName)) {
                Remove-Item -Path $file.FullName -Force
            }
        } elseif (Test-Path $tempPath) {
            Remove-Item -Path $tempPath -Force
            $LogOutput += "  -> [ERROR] FFmpeg failed; kept original file untouched."
        }
    }
}

$uniqueExisting = @($existingFolderHits | Select-Object -Unique)
$LogOutput += ""
$LogOutput += "=== SUMMARY ==="
$LogOutput += "Files scanned: $($mp3Files.Count)"
$LogOutput += "Pre-existing target <Artist>\<Genre> folders encountered: $($uniqueExisting.Count)"
foreach ($u in $uniqueExisting) {
    $LogOutput += "  [EXISTING] $u"
}

$LogOutput | Out-File -FilePath $LogFile -Encoding UTF8
Write-Host "Done. Log saved to: $LogFile (Existing target folders flagged: $($uniqueExisting.Count))" -ForegroundColor Magenta