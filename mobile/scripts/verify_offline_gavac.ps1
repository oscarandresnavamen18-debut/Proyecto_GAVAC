Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not (Test-Path 'pubspec.yaml')) {
  Write-Error 'Ejecuta este script desde el directorio raiz del proyecto Flutter (mobile).'
}

Write-Host '=== 1. Estado de Git y rama ==='
git status --short
git branch --show-current

Write-Host '=== 2. Auditoria de componentes offline y sesion ==='
git grep -n 'enrollAfterOnlineLogin\|authenticateOffline\|restoreFromOfflineRecord\|tryRestoreSession\|isOfflineSession' lib/

Write-Host '=== 3. Analisis estatico de Flutter ==='
flutter analyze

Write-Host '=== 4. Ejecucion de pruebas existentes ==='
flutter test
