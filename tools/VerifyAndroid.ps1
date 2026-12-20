[CmdletBinding()]
param(
    [string]$Apk = 'build/Darkfall-0.1.0-test.apk',
    [string]$Sdk,
    [string]$Godot,
    [switch]$Matches
)

# Read-only package inspection and desktop regression tests on the packaged assets.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Godot) {
    $exe = Join-Path (Split-Path -Parent $root) 'Godot_v4.8-stable_win64_console.exe'
    $Godot = if (Test-Path -LiteralPath $exe) { $exe } else { 'godot' }
}
$Godot = (Get-Command $Godot -ErrorAction Stop).Source
if (-not $Sdk) {
    $Sdk = Join-Path $root '.local/sdk'
    if (-not (Test-Path -LiteralPath $Sdk)) { $Sdk = $env:ANDROID_HOME }
}
$bt = Join-Path $Sdk 'build-tools/36.1.0'
Push-Location $root
try {
    $Apk = (Resolve-Path -LiteralPath $Apk).Path
    & java -jar "$bt/lib/apksigner.jar" verify --verbose --print-certs $Apk
    if ($LASTEXITCODE) { throw 'Invalid signature' }
    & "$bt/zipalign.exe" -c -P 16 4 $Apk
    if ($LASTEXITCODE) { throw 'APK alignment check failed' }
    $manifest = & "$bt/aapt.exe" dump xmltree $Apk AndroidManifest.xml
    if ($LASTEXITCODE -or -not ($manifest -match 'android.intent.category.LAUNCHER') -or ($manifest -match 'android.permission.INTERNET')) {
        throw 'Unexpected launcher or permission configuration'
    }
    $badging = & "$bt/aapt.exe" dump badging $Apk
    $badging | Select-String "^package:|^sdkVersion|targetSdkVersion|screen.landscape|native-code"
    foreach ($item in @('arm64-v8a','armeabi-v7a','screen.landscape')) {
        if (-not ($badging -match $item)) { throw "Missing $item" }
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $source = [IO.Compression.ZipFile]::OpenRead($Apk)
    $pack = Join-Path $root 'build/android-payload.zip'
    $stream = [IO.File]::Create($pack)
    $dest = [IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($item in $source.Entries) {
            if (-not $item.FullName.StartsWith('assets/') -or $item.Name -eq '') { continue }
            $name = $item.FullName.Substring(7)
            if ($name -match '^(\.local|tests|tools|docs|myket|build)/') { throw "Unexpected package content $name" }
            $out = $dest.CreateEntry($name).Open()
            $reader = $item.Open()
            try { $reader.CopyTo($out) } finally { $reader.Dispose(); $out.Dispose() }
        }
    } finally {
        $source.Dispose()
        $dest.Dispose()
        $stream.Dispose()
    }

    $checks = @('suite','interface')
    if ($Matches) { $checks += 'matches' }
    foreach ($test in $checks) {
        $params = @('--headless','--fixed-fps','60','--main-pack',$pack,'-s',"$root/tests/$test.gd",'--quit-after','950')
        if ($test -eq 'matches') { $params += @('--','18') }
        $log = & $Godot @params 2>&1
        $exitCode = $LASTEXITCODE
        $log | ForEach-Object { Write-Output "$_" }
        $end = if ($test -eq 'matches') { 'Match 17 winner [01]' } else { 'checks, 0 failed' }
        if ($exitCode -ne 0 -or ($log -match 'ERROR:') -or -not ($log -match $end)) { throw "Payload test failed in $test" }
    }
    Get-FileHash -LiteralPath $Apk -Algorithm SHA256
} finally {
    Pop-Location
}
