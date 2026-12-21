# Self-check for build_release.ps1: every refusal, and a passing -CheckOnly run
# that prints no secret. Never builds. Run:
#   powershell -ExecutionPolicy Bypass -File tool\build_release_test.ps1
$ErrorActionPreference = 'Continue'
$failures = 0
$work = Join-Path ([IO.Path]::GetTempPath()) ("vbat-release-test-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path "$work\tool", "$work\android\app" | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'build_release.ps1') "$work\tool\"
Set-Content -LiteralPath "$work\pubspec.yaml" -Value 'version: 9.9.9+9' -Encoding ascii
Set-Content -LiteralPath "$work\.gitignore" -Value 'release.env.json' -Encoding ascii
& git -C $work init -q

$secret = 'S3cr3t-Pa55'
$apiKey = 'AIza-not-for-logs'
$good = [ordered]@{
    GOOGLE_SERVER_CLIENT_ID = 'web.apps.googleusercontent.com'
    APP_LINK_HOST = 'vbat.example'
    FIREBASE_PUSH_ENABLED = 'true'
    FIREBASE_PROJECT_ID = 'vbat'
    FIREBASE_API_KEY = $apiKey
    FIREBASE_APP_ID = '1:2:android:3'
    FIREBASE_MESSAGING_SENDER_ID = '2'
}

function Write-Defines($values, $name = 'release.env.json') {
    Set-Content -LiteralPath (Join-Path $work $name) -Value ($values | ConvertTo-Json) -Encoding utf8
}

function Test-Case($title, [string[]]$arguments, [int]$code, [string]$expect) {
    $out = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$work\tool\build_release.ps1" @arguments 2>&1 |
        ForEach-Object { "$_" }) -join "`n"
    $ok = $LASTEXITCODE -eq $code -and $out -match [regex]::Escape($expect) -and
        $out -notmatch [regex]::Escape($secret) -and $out -notmatch [regex]::Escape($apiKey)
    if ($ok) { Write-Host "ok   $title" } else {
        Write-Host "FAIL $title (exit $LASTEXITCODE)`n$out"
        $script:failures++
    }
}

$https = '-ApiBaseUrl', 'https://vbat.example/api/v1', '-CheckOnly'

Test-Case 'http address is refused' @('-ApiBaseUrl', 'http://157.173.97.6:8088/api/v1', '-CheckOnly') 1 'https://'
Test-Case 'address without host is refused' @('-ApiBaseUrl', 'https://', '-CheckOnly') 1 'https://'
Test-Case 'missing key.properties is refused' $https 1 'key.properties tidak ada'

Set-Content -LiteralPath "$work\android\key.properties" -Encoding ascii -Value @(
    "storePassword=$secret", "keyPassword=$secret", 'keyAlias=upload', 'storeFile=upload.jks')
Test-Case 'missing keystore is refused' $https 1 'Keystore'
Set-Content -LiteralPath "$work\android\app\upload.jks" -Value 'x' -Encoding ascii
Set-Content -LiteralPath "$work\android\key.properties" -Encoding ascii -Value @(
    "storePassword=$secret", 'keyAlias=upload', 'storeFile=upload.jks')
Test-Case 'incomplete key.properties is refused' $https 1 "'keyPassword'"
Add-Content -LiteralPath "$work\android\key.properties" -Value "keyPassword=$secret" -Encoding ascii

Test-Case 'missing defines file is refused' $https 1 'tidak ada'
$partial = [ordered]@{} + $good
$partial.Remove('GOOGLE_SERVER_CLIENT_ID')
Write-Defines $partial
Test-Case 'missing define is refused' $https 1 "'GOOGLE_SERVER_CLIENT_ID'"
$blank = [ordered]@{} + $good
$blank.FIREBASE_APP_ID = ' '
Write-Defines $blank
Test-Case 'blank define is refused' $https 1 "'FIREBASE_APP_ID'"
$withApi = [ordered]@{} + $good
$withApi.API_BASE_URL = 'http://x'
Write-Defines $withApi
Test-Case 'API_BASE_URL in the file is refused' $https 1 'API_BASE_URL'
$badHost = [ordered]@{} + $good
$badHost.APP_LINK_HOST = 'https://vbat.example/'
Write-Defines $badHost
Test-Case 'APP_LINK_HOST with a scheme is refused' $https 1 'APP_LINK_HOST'
Write-Defines $good 'other.json'
Test-Case 'defines file outside .gitignore is refused' ($https + @('-DefinesFile', 'other.json')) 1 '.gitignore'

Write-Defines $good
Test-Case 'complete setup passes without printing secrets' $https 0 'Semua pemeriksaan lulus'

Remove-Item -Recurse -Force -LiteralPath $work
if ($failures) { Write-Host "$failures gagal"; exit 1 }
Write-Host 'Semua kasus lulus.'
