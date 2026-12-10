param(
    [string]$MusicDir = "C:\Users\brigi\Music\μюζικ",
    [string]$OutCsv = "$env:USERPROFILE\Desktop\DuplicateCandidates.csv",
    [double]$MaxDurationDiffSec = 2.0,
    [long]$MaxSizeDiffBytes = 51200, # ~50 KB; adjust (e.g., 2048) if you want strict KB matching
    [double]$MinTitleSimilarity = 0.55
)

function Get-AudioDurationSec {
    param([string]$FilePath)
    $ffprobe = Get-Command ffprobe -ErrorAction SilentlyContinue
    if ($ffprobe) {
        $raw = & ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$FilePath" 2>$null
        $val = 0.0
        if ([double]::TryParse($raw, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$val)) {
            return [math]::Round($val, 2)
        }
    }
    return $null
}

function Get-NormalizedTitle {
    param([string]$BaseName)
    $s = $BaseName.ToLowerInvariant()
    # Remove leading track numbers and bracketed tags like [Robodeath]
    $s = $s -replace '^\s*\d+\s*-\s*', ''
    $s = $s -replace '\[[^\]]*\]', ' '
    # Normalize featuring / collaboration connectors
    $s = $s -replace '\b(ft|feat|featuring)\b\.?', ' '
    $s = $s -replace '\s+[x&]\s+', ' '
    # Strip parentheticals like (Original Mix) or (ft. ...) while keeping core words
    $s = $s -replace '\([^)]*\)', ' '
    # Keep letters, numbers, and spaces
    $s = $s -replace '[^\p{L}\p{N}\s]', ' '
    $s = ($s -replace '\s+', ' ').Trim()
    return $s
}

function Get-TokenSimilarity {
    param([string]$A, [string]$B)
    if ([string]::IsNullOrWhiteSpace($A) -or [string]::IsNullOrWhiteSpace($B)) { return 0.0 }
    if ($A -eq $B) { return 1.0 }

    $tokA = @($A -split '\s+' | Where-Object { $_.Length -gt 1 } | Select-Object -Unique)
    $tokB = @($B -split '\s+' | Where-Object { $_.Length -gt 1 } | Select-Object -Unique)
    if ($tokA.Count -eq 0 -or $tokB.Count -eq 0) { return 0.0 }

    $setB = [System.Collections.Generic.HashSet[string]]::new([string[]]$tokB)
    $overlap = 0
    foreach ($t in $tokA) {
        if ($setB.Contains($t)) { $overlap++ }
    }

    $unionCount = ($tokA.Count + $tokB.Count) - $overlap
    if ($unionCount -le 0) { return 0.0 }
    return [math]::Round(($overlap / [double]$unionCount), 3)
}

Write-Host "Scanning MP3 files in $MusicDir ..." -ForegroundColor Cyan
$files = Get-ChildItem -Path $MusicDir -Filter *.mp3 -File -Recurse

$items = foreach ($f in $files) {
    $norm = Get-NormalizedTitle -BaseName $f.BaseName
    $tokens = @($norm -split '\s+' | Where-Object { $_.Length -gt 1 } | Select-Object -Unique)
    [PSCustomObject]@{
        FullName   = $f.FullName
        Name       = $f.Name
        SizeBytes  = $f.Length
        SizeKB     = [math]::Round($f.Length / 1KB, 1)
        DurationSec= Get-AudioDurationSec -FilePath $f.FullName
        NormTitle  = $norm
        Tokens     = $tokens
    }
}

# Index by token to avoid O(N^2) full scans across the whole library
$tokenIndex = @{}
for ($i = 0; $i -lt $items.Count; $i++) {
    foreach ($tok in $items[$i].Tokens) {
        if (-not $tokenIndex.ContainsKey($tok)) {
            $tokenIndex[$tok] = [System.Collections.Generic.List[int]]::new()
        }
        $tokenIndex[$tok].Add($i)
    }
}

$seenPairs = [System.Collections.Generic.HashSet[string]]::new()
$candidates = [System.Collections.Generic.List[PSObject]]::new()

for ($i = 0; $i -lt $items.Count; $i++) {
    $a = $items[$i]
    $neighborIndices = [System.Collections.Generic.HashSet[int]]::new()
    foreach ($tok in $a.Tokens) {
        if ($tokenIndex.ContainsKey($tok)) {
            foreach ($idx in $tokenIndex[$tok]) {
                if ($idx -gt $i) { [void]$neighborIndices.Add($idx) }
            }
        }
    }

    foreach ($j in $neighborIndices) {
        $pairKey = "$i|$j"
        if (-not $seenPairs.Add($pairKey)) { continue }

        $b = $items[$j]
        $sim = Get-TokenSimilarity -A $a.NormTitle -B $b.NormTitle

        $durDiff = if ($null -ne $a.DurationSec -and $null -ne $b.DurationSec) {
            [math]::Round([math]::Abs($a.DurationSec - $b.DurationSec), 2)
        } else { $null }

        $sizeDiffBytes = [math]::Abs($a.SizeBytes - $b.SizeBytes)
        $sizeDiffKB = [math]::Round($sizeDiffBytes / 1KB, 1)

        $durMatch = ($null -eq $durDiff) -or ($durDiff -le $MaxDurationDiffSec)
        $sizeMatch = ($sizeDiffBytes -le $MaxSizeDiffBytes)

        # Score 0-100: title similarity (60 pts) + duration proximity (25 pts) + size proximity (15 pts)
        $score = 0.0
        $score += [math]::Min(60.0, ($sim * 60.0))

        if ($null -ne $durDiff) {
            if ($durDiff -le $MaxDurationDiffSec) {
                $score += 25.0 * (1.0 - ($durDiff / [math]::Max(0.1, $MaxDurationDiffSec)))
            }
        } else {
            $score += 10.0
        }

        if ($sizeDiffBytes -le $MaxSizeDiffBytes) {
            $score += 15.0 * (1.0 - ($sizeDiffBytes / [math]::Max(1.0, [double]$MaxSizeDiffBytes)))
        }

        if ($sim -ge $MinTitleSimilarity -and $durMatch -and ($sizeMatch -or $sim -ge 0.85)) {
            $candidates.Add([PSCustomObject]@{
                Action        = "" # Fill with DEL_A, DEL_B, QUARANTINE_A, QUARANTINE_B, or leave blank
                Score         = [math]::Round($score, 1)
                TitleSim      = $sim
                DurDiffSec    = $durDiff
                SizeDiffKB    = $sizeDiffKB
                FileA         = $a.Name
                SizeA_KB      = $a.SizeKB
                DurA_Sec      = $a.DurationSec
                PathA         = $a.FullName
                FileB         = $b.Name
                SizeB_KB      = $b.SizeKB
                DurB_Sec      = $b.DurationSec
                PathB         = $b.FullName
            })
        }
    }
}

$sorted = $candidates | Sort-Object -Property Score -Descending
$sorted | Export-Csv -Path $OutCsv -NoTypeInformation -Encoding UTF8
Write-Host "Found $($sorted.Count) candidate pairs. Saved to: $OutCsv" -ForegroundColor Green