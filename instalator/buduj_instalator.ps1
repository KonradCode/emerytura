param(
    [switch]$Rebuild,
    [switch]$NoBump,
    [string]$LazbuildPath,
    [switch]$RefreshLazbuild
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

function Find-IsccExecutable {
    $candidates = [System.Collections.Generic.List[string]]::new()

    if ($env:ISCC_PATH) { $candidates.Add($env:ISCC_PATH.Trim()) }
    if ($env:INNO_SETUP_DIR) { $candidates.Add((Join-Path $env:INNO_SETUP_DIR.Trim() "ISCC.exe")) }

    $cmd = Get-Command iscc -ErrorAction SilentlyContinue
    if ($cmd) { $candidates.Add($cmd.Source) }

    $candidates.Add("C:\Program Files (x86)\Inno Setup 6\ISCC.exe")
    $candidates.Add("C:\Program Files\Inno Setup 6\ISCC.exe")
    $candidates.Add((Join-Path $env:LOCALAPPDATA "Programs\Inno Setup 6\ISCC.exe"))

    $regPaths = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    foreach ($regPath in $regPaths) {
        Get-ItemProperty $regPath -ErrorAction SilentlyContinue |
            Where-Object { $_.DisplayName -like "*Inno Setup*" -and $_.InstallLocation } |
            ForEach-Object { $candidates.Add((Join-Path $_.InstallLocation "ISCC.exe")) }
    }

    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path $candidate -PathType Leaf)) {
            return (Resolve-Path $candidate).Path
        }
    }
    return $null
}

if ($Rebuild) {
    $findParams = @{}
    if ($LazbuildPath) { $findParams["LazbuildPath"] = $LazbuildPath }
    if ($RefreshLazbuild) { $findParams["Refresh"] = $true }
    $lazbuild = & (Join-Path $scriptDir "znajdz_lazarusa.ps1") @findParams
    Write-Host "Uzywam lazbuild: $lazbuild" -ForegroundColor DarkGray

    if (-not $NoBump) {
        Bump-LpiBuildNumber -Path $lpiPath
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

$iscc = Find-IsccExecutable
if (-not $iscc) {
    Write-Host "Nie znaleziono Inno Setup (ISCC.exe)." -ForegroundColor Yellow
    Write-Host "Zainstaluj Inno Setup 6 poleceniem:" -ForegroundColor Cyan
    Write-Host "  winget install --id JRSoftware.InnoSetup --source winget --accept-source-agreements --accept-package-agreements"
    exit 1
}

Write-Host "Uzywam ISCC: $iscc" -ForegroundColor DarkGray
& $iscc $issPath
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Gotowe! Instalator utworzono w: $(Join-Path $scriptDir 'output')" -ForegroundColor Green
