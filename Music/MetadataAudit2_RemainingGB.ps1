$root = "C:\Users\brigi\Music\μюζικ"
$rows = Import-Csv "$root\MetadataAudit_Remaining.tsv" -Delimiter "`t" |
    Where-Object { $_.Genre -in @("Neurohop", "Neurofunk") }

$stats = $rows | ForEach-Object {
    $p = Join-Path $root $_.RelativePath
    if (Test-Path -LiteralPath $p) { (Get-Item -LiteralPath $p).Length }
} | Measure-Object -Sum

[PSCustomObject]@{
    Tracks  = $rows.Count
    Size_MB = [math]::Round($stats.Sum / 1MB, 2)
    Size_GB = [math]::Round($stats.Sum / 1GB, 2)
}