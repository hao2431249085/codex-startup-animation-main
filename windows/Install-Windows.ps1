$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$launcher = Join-Path $PSScriptRoot 'Launch-Codex.ps1'
if (-not (Test-Path -LiteralPath $launcher -PathType Leaf)) { throw "Missing launcher: $launcher" }

$powerShell = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$package = Get-AppxPackage -Name 'OpenAI.Codex' -ErrorAction SilentlyContinue | Select-Object -First 1
$codexExecutable = if ($package) { Join-Path $package.InstallLocation 'app\ChatGPT.exe' } else { $null }
$iconLocation = if ($codexExecutable -and (Test-Path -LiteralPath $codexExecutable -PathType Leaf)) { "$codexExecutable,0" } else { (Join-Path $env:WINDIR 'System32\shell32.dll') + ',220' }

$menuFolder = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
$startMenuLink = Join-Path $menuFolder 'Codex Startup Animation.lnk'
$desktopLink = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Codex Startup Animation.lnk'
$arguments = '-NoLogo -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{0}"' -f $launcher
$shell = New-Object -ComObject WScript.Shell

foreach ($linkPath in @($startMenuLink, $desktopLink)) {
    $shortcut = $shell.CreateShortcut($linkPath)
    $shortcut.TargetPath = $powerShell
    $shortcut.Arguments = $arguments
    $shortcut.WorkingDirectory = $projectRoot
    $shortcut.WindowStyle = 7
    $shortcut.IconLocation = $iconLocation
    $shortcut.Description = 'Play the local startup animation inside the installed Codex app.'
    $shortcut.Save()
}

Write-Host 'Installed Start Menu and Desktop shortcuts:'
Write-Host "  $startMenuLink"
Write-Host "  $desktopLink"
Write-Host 'Open Codex Startup Animation to play the animation and then launch Codex.'
Write-Host 'The installer does not add an automatic Windows logon task.'
