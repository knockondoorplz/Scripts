$oneFile = "C:\Users\brigi\iCloudDrive\Downloads\Wallpapers\Raw\ScreenRecording_09-22-2026 09-44-49_1.MP4"
$testOut = "C:\Users\brigi\iCloudDrive\Downloads\Wallpapers\Raw\one_clip_test.mp4"
$vf = "scale=1366:768:force_original_aspect_ratio=increase,crop=1366:768,fps=30,format=yuv420p"

ffmpeg -y -i "$oneFile" -t 45 -vf "$vf" -an -c:v libx264 -preset veryfast -crf 20 -movflags +faststart "$testOut"