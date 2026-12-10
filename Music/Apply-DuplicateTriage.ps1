param(
    [string]$CsvPath = "$env:USERPROFILE\Desktop\DuplicateCandidates.csv",
    [string]$QuarantineDir = "C:\Users\brigi\Desktop\New folder\DuplicateQuarantine",
    [bool]$DryRun = $true
)

if (-not (Test-Path $CsvPath)) {
    throw "CSV not found at $CsvPath"
}

$rows = Import-Csv -Path $CsvPath | Where-Object { -not [string]::IsNullOrWhiteSpace($_.Action) }

foreach ($r in $rows) {
    $act = $r.Action.Trim().ToUpperInvariant()
    switch ($act) {
        "QUARANTINE_A" {
            if (-not $DryRun) {
                New-Item -ItemType Directory -Path $QuarantineDir -Force | Out-Null
                Move-Item -Path $r.PathA -Destination $QuarantineDir -Force
            }
            Write-Host "[DryRun=$DryRun] QUARANTINE A: $($r.PathA)"
        }
        "QUARANTINE_B" {
            if (-not $DryRun) {
                New-Item -ItemType Directory -Path $QuarantineDir -Force | Out-Null
                Move-Item -Path $r.PathB -Destination $QuarantineDir -Force
            }
            Write-Host "[DryRun=$DryRun] QUARANTINE B: $($r.PathB)"
        }
        "DEL_A" {
            if (-not $DryRun) { Remove-Item -Path $r.PathA -Force }
            Write-Host "[DryRun=$DryRun] DELETE A: $($r.PathA)"
        }
        "DEL_B" {
            if (-not $DryRun) { Remove-Item -Path $r.PathB -Force }
            Write-Host "[DryRun=$DryRun] DELETE B: $($r.PathB)"
        }
        default {
            Write-Warning "Unknown Action '$($r.Action)' for pair ($($r.FileA) | $($r.FileB)) - skipped."
        }
    }
}