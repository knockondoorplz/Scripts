Set-Location "C:\Users\brigi\Music\μюζικ\FL Demos"

foreach ($name in $CustomMap.Keys) {
    $item = $CustomMap[$name]
    $artist = $item.Artist
    $title = $item.Title
    $tempFile = "temp_$name"

    ffmpeg -i "$name" -metadata artist="$artist" -metadata title="$title" -codec copy "$tempFile" -y
    Move-Item -Path "$tempFile" -Destination "$name" -Force
}