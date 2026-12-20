[CmdletBinding()]
param(
    [ValidateSet('Test','Matches','Windows','AndroidTest','AndroidRelease')]
    [string]$Target = 'Test',
    [string]$Godot,
    [switch]$SystemProfile
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Godot) {
    $sibling = Join-Path (Split-Path -Parent $root) 'Godot_v4.8-stable_win64_console.exe'
    if (Test-Path -LiteralPath $sibling) { $Godot = $sibling }
    else { $Godot = (Get-Command godot -ErrorAction Stop).Source }
}
$Godot = (Get-Command $Godot -ErrorAction Stop).Source

function Invoke-DarkfallEngine {
    param([string[]]$Arguments, [string]$RequiredText)
    $output = & $Godot --headless --path $root @Arguments 2>&1
    $code = $LASTEXITCODE
    $output | ForEach-Object { Write-Output "$_" }
    $log = $output -join [Environment]::NewLine
    if ($code -ne 0 -or $log -match '(?m)^(SCRIPT )?ERROR:' -or ($RequiredText -and $log -notmatch $RequiredText)) {
        throw "Godot check failed ($code). See output above."
    }
}

$environmentNames = @('APPDATA','LOCALAPPDATA','ANDROID_HOME','ANDROID_SDK_ROOT','ANDROID_USER_HOME',
    'GODOT_ANDROID_KEYSTORE_RELEASE_PATH','GODOT_ANDROID_KEYSTORE_RELEASE_USER','GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD')
$previous = @{}
foreach ($name in $environmentNames) {
    $previous[$name] = [Environment]::GetEnvironmentVariable($name)
}
Push-Location $root
try {
    if (-not $SystemProfile -and (Test-Path -LiteralPath '.local/AppData/Godot/export_templates/4.8.stable')) {
        $env:APPDATA = Join-Path $root '.local/AppData'
        $env:LOCALAPPDATA = Join-Path $root '.local/Local'
        $env:ANDROID_HOME = Join-Path $root '.local/sdk'
        $env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
        $env:ANDROID_USER_HOME = Join-Path $root '.local/android-user'
    }
    $null = New-Item -ItemType Directory -Force -Path 'build'
    if (-not (Test-Path -LiteralPath 'build/.gdignore')) {
        $null = New-Item -ItemType File -Path 'build/.gdignore'
    }
    if (-not (Test-Path -LiteralPath '.godot/imported')) {
        Invoke-DarkfallEngine -Arguments @('--import')
    }
    switch ($Target) {
        'Test' {
            Invoke-DarkfallEngine -Arguments @('--quit-after','8')
            Invoke-DarkfallEngine -Arguments @('-s','res://tests/suite.gd') -RequiredText 'Suite: \d+ checks, 0 failed'
            Invoke-DarkfallEngine -Arguments @('--fixed-fps','60','-s','res://tests/interface.gd','--quit-after','950') -RequiredText 'Interface: \d+ checks, 0 failed'
            Invoke-DarkfallEngine -Arguments @('--fixed-fps','60','-s','res://tests/mixer.gd','--quit-after','300') -RequiredText 'Mixer PASS'
            Invoke-DarkfallEngine -Arguments @('--fixed-fps','60','-s','res://tests/audio_events.gd','--quit-after','300') -RequiredText 'Gameplay audio: \d+ checks, 0 failed'
            Invoke-DarkfallEngine -Arguments @('--fixed-fps','60','-s','res://tests/audio_qa.gd','--quit-after','300') -RequiredText 'Preview UI PASS 82'
        }
        'Matches' {
            Invoke-DarkfallEngine -Arguments @('-s','res://tests/matches.gd','--','18') -RequiredText 'Match 17 winner [01]'
        }
        'Windows' {
            Invoke-DarkfallEngine -Arguments @('--export-release','Windows Desktop','build/Darkfall.exe')
            Invoke-DarkfallEngine -Arguments @('--main-pack','build/Darkfall.exe','--fixed-fps','60','-s',"$root/tests/interface.gd",'--quit-after','950') -RequiredText 'Interface: \d+ checks, 0 failed'
            Get-FileHash -LiteralPath 'build/Darkfall.exe' -Algorithm SHA256
        }
        'AndroidTest' {
            $testKey = Join-Path $env:APPDATA 'Godot/keystores/debug.keystore'
            if (-not (Test-Path -LiteralPath $testKey)) {
                Invoke-DarkfallEngine -Arguments @('--export-debug','Android','build/Darkfall-debug.apk')
                Get-FileHash -LiteralPath 'build/Darkfall-debug.apk'
            } else {
                # Public debug defaults are only used for the local test artifact.
                $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $testKey
                $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = 'androiddebugkey'
                $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = 'android'
                Invoke-DarkfallEngine -Arguments @('--export-release','Android','build/Darkfall-0.1.0-test.apk')
                Get-FileHash -LiteralPath 'build/Darkfall-0.1.0-test.apk'
            }
        }
        'AndroidRelease' {
            if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH -or -not $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER -or
                -not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -or $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER -eq 'androiddebugkey') {
                throw 'Supply the three production signing variables described in README.md.'
            }
            Invoke-DarkfallEngine -Arguments @('--export-release','Android','build/Darkfall-myket.apk')
            Get-FileHash -LiteralPath 'build/Darkfall-myket.apk'
        }
    }
} finally {
    Pop-Location
    foreach ($name in $environmentNames) {
        [Environment]::SetEnvironmentVariable($name,$previous[$name])
    }
}
