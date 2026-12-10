# Master Music Library Organizer & Metadata Cleaner (v5 - Final Polish)
param(
    [string]$SourceDir = "C:\Users\brigi\Music\μюζικ\Community Mix Promotions - Robodeath", # Point to Robodeath or Tearout folder
    [string]$MasterMusicDir = "C:\Users\brigi\Music\μюζικ",
    [bool]$DryRun = $true # Set to $false when ready to execute!
)

$LogFile = "$env:USERPROFILE\Desktop\MusicOrganizationLog.txt"
$LogOutput = @()
$LogOutput += "=== MUSIC ORGANIZER (DryRun: $DryRun) ==="

$mp3Files = Get-ChildItem -Path $SourceDir -Filter *.mp3 -Recurse

foreach ($file in $mp3Files) {
    $fileName = $file.BaseName
    $parentFolderName = $file.Directory.Name # Fallback genre if brackets are missing
    
    # 0. STRIP LEADING TRACK NUMBERS FIRST (e.g., "352 - " or "001 - ")
    $cleanFileName = $fileName -replace '^\s*\d+\s*-\s*', ''

    # 1. Extract Genre from Brackets (Take ONLY the first genre if multiple exist, e.g., Deathstep⧸Robostep -> Deathstep)
    # Also ignore joke/exclusion tags like [April Fool's!]
    $genre = $parentFolderName
    $album = $parentFolderName
    
    if ($cleanFileName -match '^\s*\[([^\]]+)\]') {
        $rawBracket = $Matches[1]
        if ($rawBracket -notmatch "April Fool's") {
            # Split by slash/multigenre and take the FIRST one only
            $primaryGenreCandidate = ($rawBracket -split '[⧸/]')[0].Trim()
            if ($primaryGenreCandidate -ne "") {
                $genre = $primaryGenreCandidate
            }
            # Album can keep the full multi-tag description if desired
            $album = $rawBracket -replace '[⧸/]', ' - '
        }
    }

    # 2. Strip remaining brackets and extra spaces
    $strippedName = $cleanFileName -replace '^\s*(?:\[[^\]]+\]\s*)+', ''
    
    # 3. Split by the main ' - ' separator between Artist and Title (Ensuring hyphens in names like D-Jahsta don't break it)
    if ($strippedName -match '^(.*?)\s+-\s+(.+)$') {
        $artistBlock = $Matches[1].Trim()
        $songTitle = $Matches[2].Trim()
    } else {
        $artistBlock = "Unknown Artist"
        $songTitle = $strippedName
    }

    # 4. Parse Primary Artist vs Contributing Artists safely
    $artistSeparators = '\s*,\s*|\s+&\s+|\s+[xX]\s+'
    $rawArtists = $artistBlock -split $artistSeparators
    
    $cleanArtists = [System.Collections.Generic.List[string]]::new()
    foreach ($a in $rawArtists) {
        $cleaned = [string]$a.Trim()
        if ($cleaned -ne "") { $cleanArtists.Add($cleaned) }
    }

    $primaryArtist = if ($cleanArtists.Count -gt 0 -and $cleanArtists[0].Length -gt 1) { 
        [string]$cleanArtists[0] 
    } else { 
        [string]$artistBlock 
    }
    
    $remainingArtists = [System.Collections.Generic.List[string]]::new()
    if ($cleanArtists.Count -gt 1) {
        for ($i = 1; $i -lt $cleanArtists.Count; $i++) {
            $remainingArtists.Add([string]$cleanArtists[$i])
        }
    }

    # 5. Format Title with (ft. ...) if collaborators exist
    $finalTitle = [string]$songTitle
    if ($remainingArtists.Count -gt 0 -and $remainingArtists.Count -le 2 -and $finalTitle -notmatch 'ft\.|feat\.') {
        $ftString = $remainingArtists -join " & "
        if ($finalTitle -notmatch [regex]::Escape($ftString)) {
            $finalTitle = "$songTitle (ft. $ftString)"
        }
    }

    $contributingTag = if ($remainingArtists.Count -gt 0) { $remainingArtists -join ", " } else { "" }

    # 6. Determine Destination Folder Structure: C:\Users\brigi\Music\μюζικ\<PrimaryArtist>\<Genre>\
    $artistFolder = Join-Path $MasterMusicDir $primaryArtist
    $albumFolder = Join-Path $artistFolder $genre

    # Log planned actions
    $LogOutput += "--------------------------------------------------"
    $LogOutput += "File:      $($file.Name)"
    $LogOutput += "  -> Primary Artist:   $primaryArtist"
    $LogOutput += "  -> Contributing:     $contributingTag"
    $LogOutput += "  -> Title:            $finalTitle"
    $LogOutput += "  -> Genre:            $genre"
    $LogOutput += "  -> Album:            $album"
    $LogOutput += "  -> Target Dir:       $albumFolder"

    # Execute if not a dry run
    if (-not $DryRun) {
        if (-not (Test-Path $albumFolder)) {
            New-Item -ItemType Directory -Path $albumFolder -Force | Out-Null
        }
        
        $newFileName = "$primaryArtist - $finalTitle.mp3"
        $destPath = Join-Path $albumFolder $newFileName
        $tempTagPath = Join-Path $file.DirectoryName "temp_$($file.Name)"

        # Use FFmpeg to update tags in-place (Separating Genre and Album properly)
        & ffmpeg -i "$($file.FullName)" -metadata artist="$primaryArtist" -metadata title="$finalTitle" -metadata genre="$genre" -metadata album="$album" -metadata composer="$contributingTag" -codec copy "$tempTagPath" -y 2>&1 | Out-Null

        if (Test-Path $tempTagPath) {
            Move-Item -Path $tempTagPath -Destination "$destPath" -Force
            if ($file.FullName -ne $destPath) {
                Remove-Item $file.FullName -Force
            }
        }
    }
}

$LogOutput | Out-File -FilePath $LogFile -Encoding utf8
Write-Host "=== SCRIPT COMPLETE. Log saved to Desktop: MusicOrganizationLog.txt ===" -ForegroundColor Magenta