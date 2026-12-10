# Master Music Library Organizer & Metadata Cleaner (v8)
param(
    [string[]]$SourceDirs = @(
        "C:\Users\brigi\Music\μюζικ\Staging"
    ),
    [string]$MasterMusicDir = "C:\Users\brigi\Music\μюζικ",
    [string[]]$ExcludeBrackets = @("April Fool's!", "Doom Eternal"),
    [string]$DefaultNoBracketGenre = "Deathstep",
    [string]$AlbumOverride = "",
    [bool]$KeepExistingBatchCreditWhenAlone = $true,
    [bool]$UseUnicodeColonInFolderName = $true,
    [bool]$DryRun = $true
)

$LogFile = "C:\Users\brigi\Music\μюζικ\MusicOrganizationLog_v8.txt"
$LogOutput = [System.Collections.Generic.List[string]]::new()
$LogOutput.Add("=== MUSIC ORGANIZER v8 (DryRun: $DryRun) ===")
$LogOutput.Add("Master Dir: $MasterMusicDir")
$LogOutput.Add("")

# Canonical artist name map (INHUMAN kept separate as its own entity)
$ArtistAliases = @{
    "code: pandorum"   = "Code: Pandorum"
    "code： pandorum"  = "Code: Pandorum"
    "code:pandorum"    = "Code: Pandorum"
    "code：pandorum"   = "Code: Pandorum"
    "code pandorum"    = "Code: Pandorum"
    "code_pandorum"    = "Code: Pandorum"
    "code - pandorum"  = "Code: Pandorum"
    "pao"              = "Pao"
}

# Keyed by lowercase filename (without extension)
$TrackArtistOverrides = @{
    "born of osiris - abstract art (tengraphs & 2fac3d remix)" = "TenGraphs"
}

$NoiseCreditTokens = @(
    "competition", "remix competition", "remix contest",
    "premiere", "free dl", "official", "official video", "official music video"
)

function Normalize-ArtistName {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) { return "" }
    $clean = ($Name -replace '\s+', ' ').Trim()
    $lookupKey = (($clean -replace '：', ':') -replace '\s+', ' ').Trim().ToLowerInvariant()
    if ($ArtistAliases.ContainsKey($lookupKey)) {
        return $ArtistAliases[$lookupKey]
    }
    return $clean
}

function Normalize-ArtistMentionsInText {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return $Text }
    return [regex]::Replace($Text, 'Code[：:_\s-]+Pandorum', 'Code: Pandorum', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
}

function ConvertTo-SafePathSegment {
    param([string]$Value)
    if ($UseUnicodeColonInFolderName) {
        # U+A789 (Modifier Letter Colon) looks identical to ':' in Explorer while valid on NTFS
        $s = $Value -replace ':\s*', ([char]0xA789 + ' ')
    } else {
        $s = $Value -replace ':', ' -'
    }
    $s = $s -replace '[<>:"/\\|?*]', '_'
    $s = ($s -replace '\s+', ' ').Trim().TrimEnd('.')
    if ([string]::IsNullOrWhiteSpace($s)) { return "Unknown" }
    return $s
}

$mp3Files = foreach ($src in $SourceDirs) {
    if (Test-Path -LiteralPath $src) {
        Get-ChildItem -LiteralPath $src -Filter *.mp3 -File -Recurse
    } else {
        $LogOutput.Add("[WARN] SourceDir not found, skipped: $src")
    }
}

$existingFolderHits = [System.Collections.Generic.List[string]]::new()

foreach ($file in $mp3Files) {
    $fileName = $file.BaseName
    $parentFolderName = $file.Directory.Name
    $fullPathLower = $file.FullName.ToLowerInvariant()

    # Single ffprobe call for existing tags
    $existingGenre = ""
    $existingComposer = ""
    if (Get-Command ffprobe -ErrorAction SilentlyContinue) {
        $probeLines = & ffprobe -v error -show_entries format_tags=genre,composer -of default=noprint_wrappers=1:nokey=0 -- "$($file.FullName)" 2>$null
        foreach ($pl in $probeLines) {
            if ($pl -match '^TAG:genre=(.*)$')    { $existingGenre    = $Matches[1].Trim() }
            if ($pl -match '^TAG:composer=(.*)$') { $existingComposer = $Matches[1].Trim() }
        }
    }

    # 1. Strip leading track numbers
    $workName = $fileName -replace '^\s*\d{1,3}(?:\s*-\s*|\.\s*)', ''

    # 2. Extract leading bracket tag & set Genre / Album
    $hasBracket = $false
    $album = if (-not [string]::IsNullOrWhiteSpace($AlbumOverride)) { $AlbumOverride } else { $parentFolderName }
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
            if ([string]::IsNullOrWhiteSpace($AlbumOverride)) {
                $album = ($rawBracket -replace '⧸', '/').Trim()
            }
            $firstGenre = (($rawBracket -replace '⧸', '/') -split '[/|]')[0].Trim()
            if (-not [string]::IsNullOrWhiteSpace($firstGenre)) {
                $genre = $firstGenre
            }
        }

        $workName = $workName -replace '^\s*(?:\[[^\]]+\]\s*(?:-\s*)?)+', ''
    }

    if (-not $hasBracket) {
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

    # 3. Split Artist block vs Title on ' - ' (with clean folder fallback)
    if ($workName -match '^(.*?)\s+-\s+(.+)$') {
        $artistBlock = $Matches[1].Trim()
        $songTitle   = $Matches[2].Trim()
    } else {
        # Strip trailing " - ReleaseTitle" if falling back to a folder like "Moth - Disconnected"
        $artistBlock = ($parentFolderName -replace '\s+-\s+.*$', '').Trim()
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
            if ($artists[$i] -ne $primaryArtist) {
                $extraArtists.Add($artists[$i])
            }
        }
    }

    # Extract remix/guest credits from parentheses (filtering out noise tokens and preserving "Mr.")
    $creditExtras = [System.Collections.Generic.List[string]]::new()
    foreach ($ea in $extraArtists) { $creditExtras.Add($ea) }

    $parenMatches = [regex]::Matches($songTitle, '\(([^)]+)\)')
    foreach ($pm in $parenMatches) {
        $inside = $pm.Groups[1].Value
        if ($inside -match '(?i)\b(remix|bootleg|vip|flip|edit|ft\.?|feat\.?)\b') {
            $cleanedInside = $inside -replace '(?i)\b(remix|bootleg|vip|flip|edit|ft\.?|feat\.?)\b', ''
            foreach ($part in ($cleanedInside -split '\s*,\s*|\s+&\s+|\s+[xX]\s+|(?<!\bMr)\.\s+')) {
                $normCredit = Normalize-ArtistName -Name $part
                if (-not [string]::IsNullOrWhiteSpace($normCredit) `
                    -and $normCredit -ne $primaryArtist `
                    -and ($NoiseCreditTokens -notcontains $normCredit.ToLowerInvariant())) {
                    $creditExtras.Add($normCredit)
                }
            }
        }
    }

    # Apply single-track / specific-track overrides
    $overrideKey = $file.BaseName.Trim().ToLowerInvariant()
    if ($TrackArtistOverrides.ContainsKey($overrideKey)) {
        $overrideArtist = Normalize-ArtistName -Name $TrackArtistOverrides[$overrideKey]
        if (-not [string]::IsNullOrWhiteSpace($overrideArtist) -and $overrideArtist -ne $primaryArtist) {
            if ($primaryArtist -notin $creditExtras) {
                $creditExtras.Insert(0, $primaryArtist)
            }
            $primaryArtist = $overrideArtist
        }
    }

    # 5. Format Title cleanly without stacking duplicate (ft. ...) blocks
    $finalTitle = Normalize-ArtistMentionsInText -Text $songTitle
    if ($extraArtists.Count -gt 0 -and $finalTitle -notmatch '(?i)\b(ft|feat)\.?\b') {
        $ftList = $extraArtists -join ", "
        if ($finalTitle -match '^(.*?)(\s*\([^)]*(?:remix|bootleg|vip|flip|edit)[^)]*\))(.*)$') {
            # Place (ft. ...) before the Remix/VIP tag: "Song (ft. A, B) (Remix)"
            $finalTitle = "$($Matches[1].Trim()) (ft. $ftList)$($Matches[2])$($Matches[3])"
        } else {
            $finalTitle = "$finalTitle (ft. $ftList)"
        }
    }
    $finalTitle = ($finalTitle -replace '\s{2,}', ' ').Trim()

    # Build Contributing (composer) tag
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
    $alreadyExists = Test-Path -LiteralPath $targetFolder

    if ($alreadyExists) {
        $existingFolderHits.Add($targetFolder)
    }

    $LogOutput.Add("--------------------------------------------------")
    $LogOutput.Add("Source File:       $($file.FullName)")
    $LogOutput.Add("  -> Primary Artist:   $primaryArtist")
    $LogOutput.Add("  -> Contributing:     $contributingTag")
    $LogOutput.Add("  -> Title:            $finalTitle")
    $LogOutput.Add("  -> Genre:            $genre")
    $LogOutput.Add("  -> Album:            $album")
    $LogOutput.Add("  -> Target Folder:    $targetFolder")
    if ($alreadyExists) {
        $LogOutput.Add("  -> [FAILSAFE ALERT] Target genre folder ALREADY EXISTS!")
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

        if ($LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath $tempPath)) {
            Move-Item -LiteralPath $tempPath -Destination $destPath -Force
            if ($file.FullName -ne $destPath -and (Test-Path -LiteralPath $file.FullName)) {
                Remove-Item -LiteralPath $file.FullName -Force
            }
        } elseif (Test-Path -LiteralPath $tempPath) {
            Remove-Item -LiteralPath $tempPath -Force
            $LogOutput.Add("  -> [ERROR] FFmpeg failed; kept original file untouched.")
        }
    }
}

$uniqueExisting = @($existingFolderHits | Select-Object -Unique)
$LogOutput.Add("")
$LogOutput.Add("=== SUMMARY ===")
$LogOutput.Add("Files scanned: $($mp3Files.Count)")
$LogOutput.Add("Pre-existing target <Artist>\<Genre> folders encountered: $($uniqueExisting.Count)")
foreach ($u in $uniqueExisting) {
    $LogOutput.Add("  [EXISTING] $u")
}

$LogOutput | Out-File -FilePath $LogFile -Encoding UTF8
Write-Host "Done. Log saved to: $LogFile (Existing target folders flagged: $($uniqueExisting.Count))" -ForegroundColor Magenta