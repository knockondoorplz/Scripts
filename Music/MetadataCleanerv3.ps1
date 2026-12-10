# Master Music Library Organizer & Metadata Cleaner (v7)
param(
    [string[]]$SourceDirs = @(
        "C:\Users\brigi\Music\μюζικ\UNKSRA - Robodeath",
        "C:\Users\brigi\Music\μюζικ\Moth - Disconnected",
        "C:\Users\brigi\Music\μюζικ\Bloodset, UNKSRA - The Beast",
        "C:\Users\brigi\Music\μюζικ\Bass Riot - Robodeath",
        "C:\Users\brigi\Music\μюζικ\Community Mix Promotions - Robodeath"
    ),
    [string]$MasterMusicDir = "C:\Users\brigi\Music\μюζικ",
    [string[]]$ExcludeBrackets = @("April Fool's!"),
    [string]$DefaultNoBracketGenre = "Deathstep",
    [bool]$KeepExistingBatchCreditWhenAlone = $true,
    [bool]$DryRun = $true
)

$LogFile = "C:\Users\brigi\Music\μюζικ\MusicOrganizationLog_v7.txt"
$LogOutput = @()
$LogOutput += "=== MUSIC ORGANIZER v7 (DryRun: $DryRun) ==="
$LogOutput += "Master Dir: $MasterMusicDir"
$LogOutput += ""

# Canonical artist name map (maps variants -> canonical display name)
$ArtistAliases = @{
    "code: pandorum"  = "Code: Pandorum"
    "code： pandorum" = "Code: Pandorum"
    "code pandorum"   = "Code: Pandorum"
    "inhuman"         = "Code: Pandorum"
    "pao"             = "Pao"
}

function Normalize-ArtistName {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) { return "" }
    $clean = ($Name -replace '\s+', ' ').Trim()
    # Normalize fullwidth colon to standard colon before lookup
    $lookupKey = (($clean -replace '：', ':') -replace '\s+', ' ').Trim().ToLowerInvariant()
    if ($ArtistAliases.ContainsKey($lookupKey)) {
        return $ArtistAliases[$lookupKey]
    }
    return $clean
}

function Normalize-ArtistMentionsInText {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return $Text }
    $out = $Text
    # Replace Code: Pandorum variants anywhere in title/credits
    $out = [regex]::Replace($out, 'Code[：:\s]+Pandorum', 'Code: Pandorum', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    return $out
}

function ConvertTo-SafePathSegment {
    param([string]$Value)
    $s = $Value -replace ':', ' -'
    $s = $s -replace '[<>:"/\\|?*]', '_'
    $s = ($s -replace '\s+', ' ').Trim().TrimEnd('.')
    if ([string]::IsNullOrWhiteSpace($s)) { return "Unknown" }
    return $s
}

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
    $fullPathLower = $file.FullName.ToLowerInvariant()

    # Read existing tags via ffprobe if available
    $existingGenre = ""
    $existingComposer = ""
    if (Get-Command ffprobe -ErrorAction SilentlyContinue) {
        $existingGenre = (& ffprobe -v error -show_entries format_tags=genre -of default=noprint_wrappers=1:nokey=1 "$($file.FullName)" 2>$null).Trim()
        $existingComposer = (& ffprobe -v error -show_entries format_tags=composer -of default=noprint_wrappers=1:nokey=1 "$($file.FullName)" 2>$null).Trim()
    }

    # 1. Strip leading track numbers (e.g., "045 - " or "12. ")
    $workName = $fileName -replace '^\s*\d{1,3}(?:\s*-\s*|\.\s*)', ''

    # 2. Extract leading bracket tag & set Genre / Album
    $hasBracket = $false
    $album = $parentFolderName
    $genre = $null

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
            $hasBracket = $true
            $album = ($rawBracket -replace '⧸', '/').Trim()
            $firstGenre = ($album -split '[/|]')[0].Trim()
            if (-not [string]::IsNullOrWhiteSpace($firstGenre)) {
                $genre = $firstGenre
            }
        }

        $workName = $workName -replace '^\s*(?:\[[^\]]+\]\s*(?:-\s*)?)+', ''
    }

    if (-not $hasBracket) {
        $album = $parentFolderName
        if ($fullPathLower -like "*bass riot - robodeath*" -or $parentFolderName -match '(?i)robodeath') {
            $genre = "Robodeath"
        } elseif (-not [string]::IsNullOrWhiteSpace($existingGenre) -and $existingGenre -notin @("Music", "People & Blogs", "Other")) {
            $genre = $existingGenre
        } else {
            $genre = $DefaultNoBracketGenre
        }
    } elseif ([string]::IsNullOrWhiteSpace($genre)) {
        $genre = $DefaultNoBracketGenre
    }

    # 3. Split Artist block vs Title on ' - ' (preserving hyphens inside names like D-Jahsta)
    if ($workName -match '^(.*?)\s+-\s+(.+)$') {
        $artistBlock = $Matches[1].Trim()
        $songTitle   = $Matches[2].Trim()
    } else {
        $artistBlock = $parentFolderName
        $songTitle   = $workName.Trim()
    }

    # 4. Split multi-artist list into Primary Artist + Contributing Artists
    $artistSeparators = '\s*,\s*|\s+&\s+|\s+[xX]\s+'
    $rawParts = $artistBlock -split $artistSeparators
    $artists = [System.Collections.Generic.List[string]]::new()
    foreach ($p in $rawParts) {
        $normA = Normalize-ArtistName -Name $p
        if (-not [string]::IsNullOrWhiteSpace($normA)) {
            $artists.Add($normA)
        }
    }

    $primaryArtist = if ($artists.Count -gt 0) { $artists[0] } else { Normalize-ArtistName -Name $artistBlock }
    $extraArtists  = [System.Collections.Generic.List[string]]::new()
    if ($artists.Count -gt 1) {
        for ($i = 1; $i -lt $artists.Count; $i++) {
            $extraArtists.Add($artists[$i])
        }
    }

    # Extract remix/guest credits from parentheses if present (e.g., "(Code: Pandorum Remix)")
    $creditExtras = [System.Collections.Generic.List[string]]::new()
    foreach ($ea in $extraArtists) { $creditExtras.Add($ea) }

    $parenMatches = [regex]::Matches($songTitle, '\(([^)]+)\)')
    foreach ($pm in $parenMatches) {
        $inside = $pm.Groups[1].Value
        if ($inside -match '(?i)\b(remix|bootleg|vip|flip|edit|ft\.?|feat\.?)\b') {
            $cleanedInside = $inside -replace '(?i)\b(remix|bootleg|vip|flip|edit|ft\.?|feat\.?)\b', ''
            foreach ($part in ($cleanedInside -split '\s*,\s*|\s+&\s+|\s+[xX]\s+')) {
                $normCredit = Normalize-ArtistName -Name $part
                if (-not [string]::IsNullOrWhiteSpace($normCredit) -and $normCredit -ne $primaryArtist) {
                    $creditExtras.Add($normCredit)
                }
            }
        }
    }

    # 5. Format Title with (ft. ...) if extra artists exist from the prefix and aren't already in title
    $finalTitle = Normalize-ArtistMentionsInText -Text $songTitle
    if ($extraArtists.Count -gt 0 -and $finalTitle -notmatch '(?i)\b(ft|feat)\b') {
        $ftList = $extraArtists -join ", "
        $finalTitle = "$finalTitle (ft. $ftList)"
    }

    # Build Contributing (composer) tag: prefer extracted credits; otherwise handle batch tag
    $uniqueCredits = @($creditExtras | Select-Object -Unique)
    if ($uniqueCredits.Count -gt 0) {
        $contributingTag = $uniqueCredits -join ", "
    } elseif ($KeepExistingBatchCreditWhenAlone -and -not [string]::IsNullOrWhiteSpace($existingComposer)) {
        $contributingTag = Normalize-ArtistMentionsInText -Text $existingComposer
    } else {
        $contributingTag = ""
    }

    $safeArtist = ConvertTo-SafePathSegment -Value $primaryArtist
    $safeGenre  = ConvertTo-SafePathSegment -Value $genre
    $safeTitle  = ConvertTo-SafePathSegment -Value $finalTitle

    $artistFolder = Join-Path $MasterMusicDir $safeArtist
    $targetFolder = Join-Path $artistFolder $safeGenre
    $alreadyExists = Test-Path $targetFolder

    if ($alreadyExists) {
        $existingFolderHits.Add($targetFolder)
    }

    $LogOutput += "--------------------------------------------------"
    $LogOutput += "Source File:       $($file.FullName)"
    $LogOutput += "  -> Primary Artist:   $primaryArtist"
    $LogOutput += "  -> Contributing:     $contributingTag"
    $LogOutput += "  -> Title:            $finalTitle"
    $LogOutput += "  -> Genre:            $genre"
    $LogOutput += "  -> Album:            $album"
    $LogOutput += "  -> Target Folder:    $targetFolder"
    if ($alreadyExists) {
        $LogOutput += "  -> [FAILSAFE ALERT] Target genre folder ALREADY EXISTS!"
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