param(
  [Parameter(Mandatory = $true)]
  [string]$ApiBaseUrl,

  [string]$RecaptchaSiteKey = "",

  [switch]$CleanBuild
)

$ErrorActionPreference = "Stop"

if (-not $ApiBaseUrl.StartsWith("https://")) {
  throw "API_BASE_URL debe usar HTTPS."
}

if ($CleanBuild) {
  if (Test-Path "build") {
    Remove-Item -Recurse -Force "build"
  }
  flutter clean
}

flutter pub get

$defines = @("--dart-define=API_BASE_URL=$ApiBaseUrl")
if (-not [string]::IsNullOrWhiteSpace($RecaptchaSiteKey)) {
  $defines += "--dart-define=RECAPTCHA_SITE_KEY=$RecaptchaSiteKey"
}

flutter build web --release @defines
