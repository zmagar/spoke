# Start the Connect IQ simulator with connectiq before running this script.
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    monkeyc -d epix2 -f monkey.jungle -o bin\Spoke.prg -y developer_key.der -w
    if ($LASTEXITCODE -ne 0) {
        throw "Spoke build failed with exit code $LASTEXITCODE."
    }

    # The compiler emits this file only when the face defines settings.
    if (Test-Path -LiteralPath 'bin\Spoke-settings.json') {
        $settingsDir = Join-Path $env:TEMP 'com.garmin.connectiq\GARMIN\Settings'
        [System.IO.Directory]::CreateDirectory($settingsDir) | Out-Null
        Copy-Item -LiteralPath 'bin\Spoke-settings.json' -Destination (Join-Path $settingsDir 'SPOKE-settings.json') -Force
    }

    monkeydo bin\Spoke.prg epix2
    if ($LASTEXITCODE -ne 0) {
        throw "monkeydo failed with exit code $LASTEXITCODE."
    }
} finally {
    Pop-Location
}

