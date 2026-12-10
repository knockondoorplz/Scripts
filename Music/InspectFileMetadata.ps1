# Load TagLib library (available via Windows assemblies or DLL if installed)
# Alternatively, fetch basic shell metadata:
$folder = "C:\Users\brigi\Music\μюζικ\Tearout"
Get-ChildItem -Path $folder -Filter *.mp3 | ForEach-Object {
    $shell = New-Object -ComObject Shell.Application
    $folderObj = $shell.NameSpace($_.DirectoryName)
    $fileObj = $folderObj.ParseName($_.Name)
    
    [PSCustomObject]@{
        FileName   = $_.Name
        TitleTag   = $folderObj.GetDetailsOf($fileObj, 21) # 21 = Title tag
        ArtistTag  = $folderObj.GetDetailsOf($fileObj, 13) # 13 = Contributing Artist tag
    }
} | Format-Table -AutoSize