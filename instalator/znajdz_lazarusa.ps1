[CmdletBinding()]
param(
    [string]$LazbuildPath,
    [switch]$Refresh
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir = Split-Path -Parent $scriptDir
$cacheFile = Join-Path $rootDir ".lazbuild.local"

function Resolve-LazbuildCandidate {
    param([string]$Path)

    if (-not $Path) { return $null }
    $trimmed = $Path.Trim()
    if (-not $trimmed) { return $null }
    if (Test-Path $trimmed -PathType Container) {
        return (Join-Path $trimmed "lazbuild.exe")
    }
    return $trimmed
}

function Save-CachedLazbuildPath {
    param([string]$Path)

    [System.IO.File]::WriteAllText($cacheFile, $Path + [Environment]::NewLine, [System.Text.UTF8Encoding]::new($false))
}

if ($LazbuildPath) {
    $explicit = Resolve-LazbuildCandidate -Path $LazbuildPath
    if (-not $explicit -or -not (Test-Path $explicit -PathType Leaf)) {
        throw "Podana sciezka nie zawiera lazbuild.exe: $LazbuildPath"
    }
    $resolved = (Resolve-Path $explicit).Path
    Save-CachedLazbuildPath -Path $resolved
    return $resolved
}

if (-not $Refresh -and (Test-Path $cacheFile -PathType Leaf)) {
    $cached = (Get-Content -Path $cacheFile -Raw -Encoding UTF8).Trim()
    if ($cached -and (Test-Path $cached -PathType Leaf)) {
        Write-Verbose "Uzywam zapisanej lokalizacji z .lazbuild.local: $cached"
        return $cached
    }
}

$candidates = [System.Collections.Generic.List[string]]::new()

if ($env:LAZBUILD) { $candidates.Add((Resolve-LazbuildCandidate -Path $env:LAZBUILD)) }
if ($env:LAZARUS_DIR) { $candidates.Add((Join-Path $env:LAZARUS_DIR "lazbuild.exe")) }

$cmd = Get-Command "lazbuild.exe" -ErrorAction SilentlyContinue
if ($cmd) { $candidates.Add($cmd.Source) }

Get-Process -Name "lazarus" -ErrorAction SilentlyContinue | ForEach-Object {
    if ($_.Path) {
        $candidates.Add((Join-Path (Split-Path -Parent $_.Path) "lazbuild.exe"))
    }
}

$envOptPath = Join-Path $env:LOCALAPPDATA "lazarus\environmentoptions.xml"
if (Test-Path $envOptPath) {
    try {
        [xml]$envXml = Get-Content $envOptPath -ErrorAction Stop
        $lazDir = $envXml.CONFIG.EnvironmentOptions.LazarusDirectory.Value
        if ($lazDir) {
            $candidates.Add((Join-Path $lazDir "lazbuild.exe"))
        }
    }
    catch {
        # Ignore malformed local IDE config and fall back to other locations.
    }
}

$regPaths = @(
    "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
    "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
    "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
)
foreach ($regPath in $regPaths) {
    Get-ItemProperty $regPath -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -like "*Lazarus*" -and $_.InstallLocation } |
        ForEach-Object { $candidates.Add((Join-Path $_.InstallLocation "lazbuild.exe")) }
}

$dirPatterns = @(
    "C:\lazarus*",
    "D:\lazarus*",
    "C:\Program Files\Lazarus*",
    "C:\Program Files (x86)\Lazarus*",
    (Join-Path $env:LOCALAPPDATA "Programs\Lazarus*"),
    "C:\fpcupdeluxe\lazarus*",
    "C:\lazarusFpcDeluxe\lazarus*"
)
$dirPatterns | ForEach-Object {
    Get-Item $_ -ErrorAction SilentlyContinue |
        Where-Object { $_.PSIsContainer } |
        Sort-Object Name -Descending |
        ForEach-Object { $candidates.Add((Join-Path $_.FullName "lazbuild.exe")) }
}

foreach ($candidate in $candidates) {
    if ($candidate -and (Test-Path $candidate -PathType Leaf)) {
        $resolved = (Resolve-Path $candidate).Path
        Save-CachedLazbuildPath -Path $resolved
        Write-Verbose "Wykryto i zapisano lazbuild.exe w .lazbuild.local: $resolved"
        return $resolved
    }
}

throw "Nie znaleziono lazbuild.exe na komputerze lokalnym. Zainstaluj Lazarusa, dodaj lazbuild.exe do PATH, ustaw zmienna LAZBUILD/LAZARUS_DIR lub podaj -LazbuildPath."
