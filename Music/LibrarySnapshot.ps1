$Root = "C:\Users\brigi\Music\μюζικ"
$OutFile = "C:\Users\brigi\Music\μюζικ\LibrarySnapshot.txt"

$files = Get-ChildItem -Path $Root -Filter *.mp3 -File -Recurse

# 1. Folder summary (shows folder path + track count so we immediately see Anchor vs 1-off folders)
$summary = $files | Group-Object DirectoryName | Sort-Object Count -Descending | ForEach-Object {
    $relDir = $_.Name.Replace($Root, "").TrimStart("\")
    if ($relDir -eq "") { $relDir = "[ROOT]" }
    "{0,4} | {1}" -f $_.Count, $relDir
}

# 2. Compact relative file list
$tree = $files | ForEach-Object {
    $_.FullName.Replace($Root, "").TrimStart("\")
}

@(
    "=== FOLDER COUNTS (Total MP3s: $($files.Count)) ===",
    $summary,
    "",
    "=== RELATIVE FILE PATHS ===",
    $tree
) | Out-File -FilePath $OutFile -Encoding UTF8

Write-Host "Saved clean snapshot to: $OutFile" -ForegroundColor Green