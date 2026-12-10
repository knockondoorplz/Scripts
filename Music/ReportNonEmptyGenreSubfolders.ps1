$Root = "C:\Users\brigi\Music\μюζικ"
$CheckNames = @("Robodeath", "Deathstep", "Robostep", "Metalstep", "Tearout")

Get-ChildItem -Path $Root -Directory | ForEach-Object {
    $l1 = $_
    Get-ChildItem -Path $l1.FullName -Directory -ErrorAction SilentlyContinue | Where-Object {
        $CheckNames -contains $_.Name
    } | ForEach-Object {
        $files = Get-ChildItem -Path $_.FullName -File -Recurse -ErrorAction SilentlyContinue
        if ($files.Count -gt 0) {
            Write-Host "FOLDER: $($_.FullName) ($($files.Count) files)" -ForegroundColor Yellow
            $files | Select-Object -ExpandProperty Name
        }
    }
}