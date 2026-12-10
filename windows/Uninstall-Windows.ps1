$ErrorActionPreference = 'Stop'
$startMenuLink = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Codex Startup Animation.lnk'
$desktopLink = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Codex Startup Animation.lnk'

foreach ($linkPath in @($startMenuLink, $desktopLink)) {
    if (Test-Path -LiteralPath $linkPath -PathType Leaf) {
        Remove-Item -LiteralPath $linkPath -Force
        Write-Host "Removed $linkPath"
    }
}

Write-Host 'Removed the Windows launcher shortcuts. The project files and official Codex app were left in place.'
