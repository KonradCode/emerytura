param(
    [switch]$Rebuild,
    [switch]$NoBump
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $scriptDir
$issPath = Join-Path $scriptDir "emka.iss"
$lpiPath = Join-Path $rootDir "project1.lpi"

function Bump-LpiBuildNumber {
    param([string]$Path)

    $content = Get-Content -Path $Path -Raw -Encoding UTF8
    $pattern = '(<BuildNr\s+Value=")(\d+)("\s*/>)'
    if ($content -notmatch $pattern) {
        throw "Nie znaleziono elementu <BuildNr Value=""...""/> w pliku: $Path"
    }
    $oldBuild = [int]$Matches[2]
    $newBuild = $oldBuild + 1
    $updated = [regex]::Replace($content, $pattern, { param($m) "$($m.Groups[1].Value)$newBuild$($m.Groups[3].Value)" }, 1)
    [System.IO.File]::WriteAllText($Path, $updated, [System.Text.UTF8Encoding]::new($false))
    Write-Host "Podbijam BuildNr w project1.lpi: $oldBuild -> $newBuild" -ForegroundColor Cyan
}

if ($Rebuild) {
    if (-not $NoBump) {
        Bump-LpiBuildNumber -Path $lpiPath
    }

    $lazbuild = "C:\lazarus\lazbuild.exe"
    if (-not (Test-Path $lazbuild)) {
        throw "Nie znaleziono lazbuild.exe: $lazbuild"
    }
    Push-Location $rootDir
    try {
        & $lazbuild -B --bm=Release project1.lpi
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        & $lazbuild -B --bm=Win32 project1.lpi
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    }
    finally {
        Pop-Location
    }
}

$required = @(
    "emka-w64.exe",
    "emka-w32.exe",
    "dlls\libcrypto-1_1-x64.dll",
    "dlls\libssl-1_1-x64.dll",
    "dlls\libcrypto-1_1.dll",
    "dlls\libssl-1_1.dll",
    "konfig\podatki.csv",
    "konfig\waloryzacje.csv"
)
foreach ($rel in $required) {
    $full = Join-Path $rootDir $rel
    if (-not (Test-Path $full)) {
        throw "Brak wymaganego pliku do zbudowania instalatora: $full"
    }
}

$isccCandidates = @(
    "C:\Program Files (x86)\Inno Setup 6\ISCC.exe",
    "C:\Program Files\Inno Setup 6\ISCC.exe",
    (Join-Path $env:LOCALAPPDATA "Programs\Inno Setup 6\ISCC.exe")
)
$iscc = $isccCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) {
    $cmd = Get-Command iscc -ErrorAction SilentlyContinue
    if ($cmd) { $iscc = $cmd.Source }
}

if (-not $iscc) {
    Write-Host "Nie znaleziono Inno Setup (ISCC.exe)." -ForegroundColor Yellow
    Write-Host "Zainstaluj Inno Setup 6 poleceniem:" -ForegroundColor Cyan
    Write-Host "  winget install --id JRSoftware.InnoSetup --source winget --accept-source-agreements --accept-package-agreements"
    exit 1
}

& $iscc $issPath
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Gotowe! Instalator utworzono w: $(Join-Path $scriptDir 'output')" -ForegroundColor Green
