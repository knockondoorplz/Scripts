$Root = "C:\Users\brigi\Music\μюζικ"
$Out  = "C:\Users\brigi\Music\μюζικ\MetadataAudit_Remaining.tsv"

"Artist`tGenre`tAlbum`tComposer`tRelativePath" | Out-File -FilePath $Out -Encoding UTF8

Get-ChildItem -Path $Root -Filter *.mp3 -File -Recurse | ForEach-Object {
    $file = $_
    $rel  = $file.FullName.Substring($Root.Length).TrimStart('\')
    $a = ""; $g = ""; $al = ""; $c = ""

    if (Get-Command ffprobe -ErrorAction SilentlyContinue) {
        $lines = & ffprobe -v error -show_entries format_tags=artist,genre,album,composer -of default=noprint_wrappers=1:nokey=0 -- "$($file.FullName)" 2>$null
        foreach ($line in $lines) {
            if ($line -match '^TAG:artist=(.*)$')   { $a  = $Matches[1].Trim() }
            elseif ($line -match '^TAG:genre=(.*)$')  { $g  = $Matches[1].Trim() }
            elseif ($line -match '^TAG:album=(.*)$')  { $al = $Matches[1].Trim() }
            elseif ($line -match '^TAG:composer=(.*)$'){ $c  = $Matches[1].Trim() }
        }
    }

    "{0}`t{1}`t{2}`t{3}`t{4}" -f $a, $g, $al, $c, $rel | Out-File -FilePath $Out -Append -Encoding UTF8
}

Write-Host "Saved to: $Out" -ForegroundColor Green