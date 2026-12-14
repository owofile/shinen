# Locates the title (game_scarlett_master.exe) and writes game-dir.txt next to
# this script. The archive never ships the game or its path, so the deploy
# asks for it once; every later launch just reads game-dir.txt.
#
# Usage (both from deploy-shinen.bat and standalone):
#   powershell -File configure-title.ps1                  -> interactive prompt
#   powershell -File configure-title.ps1 -Path <folder>   -> direct
param([string]$Path = '')

$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$gf = Join-Path $here 'game-dir.txt'
$titleName = 'game_scarlett_master.exe'

function Test-TitleDir([string]$dir) {
    Test-Path (Join-Path $dir $titleName) -PathType Leaf
}

# Already configured and still valid? Nothing to do.
if (Test-Path $gf) {
    $existing = (Get-Content $gf -TotalCount 1).Trim()
    if ($existing -and (Test-TitleDir $existing)) {
        Write-Host ("  title already set and valid: " + $existing)
        exit 0
    }
    Write-Host "  game-dir.txt exists but the game is not there anymore; asking again."
}

if (-not $Path) {
    Write-Host "  This archive does not ship the game itself."
    Write-Host ("  Point it at your game folder - the one holding " + $titleName + ".")
    Write-Host "  Tip: drag the folder into this window, or paste its full path."
    $Path = Read-Host "  game folder (or full path to game_scarlett_master.exe)"
}

$Path = $Path.Trim().Trim('"').Trim("'")
if (-not $Path) { Write-Host "  no path given - deploy stops."; exit 1 }

# Accept either the folder or the exe itself.
if (Test-Path $Path -PathType Leaf) { $Path = Split-Path -Parent $Path }

if (-not (Test-TitleDir $Path)) {
    Write-Host ("  no " + $titleName + " in '" + $Path + "' - deploy stops.")
    Write-Host "  Run deploy-shinen.bat again with the right folder."
    exit 1
}

Set-Content -LiteralPath $gf -Value $Path -Encoding ascii
Write-Host ("  saved game-dir.txt -> " + $Path)
exit 0
