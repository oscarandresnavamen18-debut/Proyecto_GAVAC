param(
    [ValidateSet("All", "Backend", "Mobile")]
    [string]$Target = "All",
    [switch]$IncludeDev,
    [switch]$RebuildVenv
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $repoRoot

function Clear-CacheFolders {
    param([string]$BasePath)
    if (-not (Test-Path $BasePath)) { return }

    Get-ChildItem -Path $BasePath -Directory -Recurse -ErrorAction SilentlyContinue |
        Where-Object {
            $_.FullName -notmatch "\\(\.venv|build|\.dart_tool|\.git)(\\|$)" -and
            $_.Name -in @("__pycache__", ".pytest_cache", ".ruff_cache", ".mypy_cache")
        } |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue

    Get-ChildItem -Path $BasePath -File -Recurse -Filter "*.pyc" -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch "\\(\.venv|build|\.dart_tool|\.git)(\\|$)" } |
        Remove-Item -Force -ErrorAction SilentlyContinue
}

function Setup-Backend {
    Write-Host "=== Limpiando y levantando entorno Backend (Python) ===" -ForegroundColor Cyan
    $backendDir = Join-Path $repoRoot "backend"
    if (-not (Test-Path $backendDir)) {
        throw "No se encontró el directorio backend en $backendDir"
    }

    Clear-CacheFolders -BasePath $backendDir

    $venvPath = Join-Path $backendDir ".venv"
    $rootVenv = Join-Path $repoRoot ".venv"

    if ($RebuildVenv -and (Test-Path $venvPath)) {
        Remove-Item -Recurse -Force $venvPath
    }

    if (-not (Test-Path $venvPath)) {
        if (Test-Path $rootVenv) {
            Write-Host "Usando entorno virtual existente en .venv" -ForegroundColor Yellow
            $venvPath = $rootVenv
        } else {
            Write-Host "Creando entorno virtual en backend\.venv..." -ForegroundColor Yellow
            python -m venv $venvPath
        }
    }

    $pythonExe = Join-Path $venvPath "Scripts\python.exe"
    if (-not (Test-Path $pythonExe)) {
        throw "No se encontró python.exe en $pythonExe"
    }

    & $pythonExe -m pip install --upgrade pip

    $reqMain = Join-Path $backendDir "requirements.txt"
    $reqDev = Join-Path $backendDir "requirements-dev.txt"

    if (Test-Path $reqMain) {
        & $pythonExe -m pip install -r $reqMain
    } else {
        throw "No se encontró backend\requirements.txt"
    }

    if ($IncludeDev -and (Test-Path $reqDev)) {
        & $pythonExe -m pip install -r $reqDev
    }

    Write-Host "Backend listo. Paquetes instalados:" -ForegroundColor Green
    & $pythonExe -m pip list
}

function Setup-Mobile {
    Write-Host "=== Limpiando y levantando entorno Mobile (Flutter) ===" -ForegroundColor Cyan
    $mobileDir = Join-Path $repoRoot "mobile"
    $pubspec = Join-Path $mobileDir "pubspec.yaml"
    if (-not (Test-Path $pubspec)) {
        throw "No se encontró mobile\pubspec.yaml"
    }

    Clear-CacheFolders -BasePath $mobileDir

    Push-Location $mobileDir
    try {
        flutter clean
        flutter pub get
    } finally {
        Pop-Location
    }

    Write-Host "Mobile listo (flutter clean + flutter pub get completados)." -ForegroundColor Green
}

switch ($Target) {
    "All" {
        Setup-Backend
        Setup-Mobile
    }
    "Backend" {
        Setup-Backend
    }
    "Mobile" {
        Setup-Mobile
    }
}
