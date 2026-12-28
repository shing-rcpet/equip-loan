#Requires -Version 7.4
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$root = Split-Path $PSScriptRoot -Parent

dotnet restore (Join-Path $root 'EquipLoan.slnx')
Push-Location $root
try { dotnet tool restore } finally { Pop-Location }

foreach ($dir in 'src/Frontend', 'tests/E2ETests') {
    $path = Join-Path $root $dir
    if (Test-Path (Join-Path $path 'package-lock.json')) {
        Push-Location $path
        try { npm ci } finally { Pop-Location }
    }
}

if (Test-Path (Join-Path $root 'tests/E2ETests/package-lock.json')) {
    Push-Location (Join-Path $root 'tests/E2ETests')
    try { npx playwright install chromium } finally { Pop-Location }
}
