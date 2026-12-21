<#
.SYNOPSIS
Membangun app bundle rilis (Play Store) setelah menolak semua yang membuat
aplikasi rusak atau ditandatangani kunci debug. Tidak pernah mencetak rahasia.

.DESCRIPTION
Berhenti sebelum build bila:
- -ApiBaseUrl bukan alamat https:// yang lengkap;
- android/key.properties tidak ada, tidak lengkap, atau keystore-nya tidak ada;
- berkas define (bawaan release.env.json) tidak ada, ikut dilacak git, tidak
  di-gitignore, atau salah satu nilai wajib kosong.

Berkas define berisi (contoh, jangan di-commit):
{
  "GOOGLE_SERVER_CLIENT_ID": "<Web client id>.apps.googleusercontent.com",
  "APP_LINK_HOST": "<domain, tanpa https://>",
  "FIREBASE_PUSH_ENABLED": "true",
  "FIREBASE_PROJECT_ID": "...",
  "FIREBASE_API_KEY": "...",
  "FIREBASE_APP_ID": "...",
  "FIREBASE_MESSAGING_SENDER_ID": "..."
}
API_BASE_URL tidak boleh ada di berkas itu; alamatnya hanya lewat -ApiBaseUrl.

.EXAMPLE
powershell -ExecutionPolicy Bypass -File tool\build_release.ps1 -ApiBaseUrl https://vbat.example/api/v1

.EXAMPLE
powershell -ExecutionPolicy Bypass -File tool\build_release.ps1 -ApiBaseUrl https://vbat.example/api/v1 -CheckOnly
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ApiBaseUrl,
    [string]$DefinesFile = 'release.env.json',
    # Run every check, then stop without building.
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

function Stop-Release([string]$Message) {
    [Console]::Error.WriteLine("BUILD DITOLAK: $Message")
    exit 1
}

# 1. Server address: release builds cannot talk HTTP (Android blocks cleartext).
$uri = $null
if (-not [Uri]::TryCreate($ApiBaseUrl, [UriKind]::Absolute, [ref]$uri) -or
    $uri.Scheme -ne 'https' -or [string]::IsNullOrEmpty($uri.Host)) {
    Stop-Release "-ApiBaseUrl harus alamat https:// lengkap, misalnya https://domain/api/v1."
}

# 2. Release key: without it Gradle would have nothing but the debug key.
$keyFile = Join-Path $root 'android\key.properties'
if (-not (Test-Path -LiteralPath $keyFile -PathType Leaf)) {
    Stop-Release 'android/key.properties tidak ada. Buat keystore dan berkas itu dulu (README, Build Rilis Android).'
}
$keys = @{}
foreach ($line in Get-Content -LiteralPath $keyFile) {
    if ($line -match '^\s*([^#=\s][^=]*?)\s*=\s*(.*?)\s*$') { $keys[$Matches[1]] = $Matches[2] }
}
foreach ($name in 'storeFile', 'storePassword', 'keyAlias', 'keyPassword') {
    if ([string]::IsNullOrEmpty($keys[$name])) {
        Stop-Release "android/key.properties tidak memuat '$name'."
    }
}
# Gradle resolves storeFile from android/app.
$store = $keys['storeFile']
if (-not [IO.Path]::IsPathRooted($store)) { $store = Join-Path $root "android\app\$store" }
if (-not (Test-Path -LiteralPath $store -PathType Leaf)) {
    Stop-Release 'Keystore yang disebut storeFile di android/key.properties tidak ditemukan.'
}

# 3. Defines: present, never in git, and every value the release needs.
$definesPath = Join-Path $root $DefinesFile
if (-not (Test-Path -LiteralPath $definesPath -PathType Leaf)) {
    Stop-Release "Berkas define '$DefinesFile' tidak ada. Lihat contoh di bagian atas skrip ini."
}
Push-Location $root
try {
    $tracked = & git ls-files -- $DefinesFile
    if ($tracked) { Stop-Release "'$DefinesFile' dilacak git. Keluarkan dari git sebelum rilis." }
    & git check-ignore -q -- $DefinesFile
    if ($LASTEXITCODE -ne 0) { Stop-Release "'$DefinesFile' belum ada di .gitignore." }
} finally {
    Pop-Location
}
try {
    $defines = Get-Content -LiteralPath $definesPath -Raw | ConvertFrom-Json
} catch {
    Stop-Release "'$DefinesFile' bukan JSON yang valid."
}
$names = @($defines.PSObject.Properties | ForEach-Object { $_.Name })
if ($names -contains 'API_BASE_URL') {
    Stop-Release "Hapus API_BASE_URL dari '$DefinesFile'; alamat server hanya lewat -ApiBaseUrl."
}
$required = 'GOOGLE_SERVER_CLIENT_ID', 'APP_LINK_HOST', 'FIREBASE_PUSH_ENABLED',
    'FIREBASE_PROJECT_ID', 'FIREBASE_API_KEY', 'FIREBASE_APP_ID', 'FIREBASE_MESSAGING_SENDER_ID'
foreach ($name in $required) {
    if ([string]::IsNullOrWhiteSpace([string]$defines.$name)) {
        Stop-Release "Define '$name' kosong atau tidak ada di '$DefinesFile'."
    }
}
if ([string]$defines.APP_LINK_HOST -notmatch '^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$') {
    Stop-Release 'APP_LINK_HOST harus nama domain saja, tanpa https:// dan tanpa garis miring.'
}

$version = (Select-String -LiteralPath (Join-Path $root 'pubspec.yaml') -Pattern '^version:\s*(\S+)').Matches[0].Groups[1].Value
Write-Host "Server API     : $ApiBaseUrl"
Write-Host "Versi          : $version"
Write-Host "Berkas define  : $DefinesFile ($($names.Count) nilai, isinya tidak dicetak)"
Write-Host 'Kunci rilis    : android/key.properties lengkap, keystore ada'

if ($CheckOnly) {
    Write-Host 'Semua pemeriksaan lulus. Build tidak dijalankan (-CheckOnly).'
    exit 0
}

Push-Location $root
try {
    # Symbols stay outside the bundle; keep this folder per release for flutter symbolize.
    & flutter build appbundle --release --obfuscate "--split-debug-info=build/symbols/$version" "--dart-define-from-file=$DefinesFile" "--dart-define=API_BASE_URL=$ApiBaseUrl"
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    $bundle = Join-Path $root 'build\app\outputs\bundle\release\app-release.aab'
    # Public certificate only: its fingerprints go to assetlinks.json and Google Cloud.
    $keytool = Get-Command keytool -ErrorAction SilentlyContinue
    if ($keytool) {
        $cert = (& keytool -printcert -jarfile $bundle) -join "`n"
        if ($cert -match 'CN=Android Debug') { Stop-Release 'Bundle ditandatangani kunci debug. Jangan diunggah.' }
        $cert -split "`n" | Where-Object { $_ -match 'Owner:|SHA1:|SHA256:' } | ForEach-Object { Write-Host $_.Trim() }
    } else {
        Write-Host 'keytool tidak ditemukan; periksa sertifikat dengan: keytool -printcert -jarfile build\app\outputs\bundle\release\app-release.aab'
    }
    Write-Host "Selesai: $bundle"
} finally {
    Pop-Location
}
