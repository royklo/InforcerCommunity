# Windows: installs PowerShell 7 when it is missing, then InforcerCommunity. Runs in Windows PowerShell 5.1, which
# every Windows has, so keep the syntax and the characters simple (ASCII only).
#   powershell -ExecutionPolicy Bypass -File setup-windows.ps1
param([string]$ModulePath, [switch]$CheckOnly)
$ErrorActionPreference = 'Stop'

function Find-Pwsh {
    $found = @(Get-Command pwsh -All -ErrorAction SilentlyContinue | ForEach-Object { $_.Source })
    if ($env:ProgramFiles) { $found += Join-Path $env:ProgramFiles 'PowerShell\7\pwsh.exe' }
    if ($env:LOCALAPPDATA) { $found += Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\pwsh.exe' }
    foreach ($path in $found) {
        if (-not $path -or -not (Test-Path -LiteralPath $path)) { continue }
        try { $version = & $path -NoProfile -NonInteractive -Command '$PSVersionTable.PSVersion.Major' } catch { continue }
        if ("$version" -match '^\d+$' -and [int]"$version" -ge 7) { return $path }
    }
}

$pwsh = Find-Pwsh
if ($pwsh) { Write-Host "PowerShell 7: found ($pwsh)" }
elseif ($CheckOnly) { Write-Host 'PowerShell 7: missing'; exit 1 }
else {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host 'PowerShell 7 is missing and winget is not available on this computer.'
        Write-Host 'Download and install it from https://github.com/PowerShell/PowerShell/releases/latest (the .msixbundle file), then run this script again.'
        exit 1
    }
    Write-Host 'Installing PowerShell 7 with winget...'
    & winget install --id Microsoft.PowerShell --exact --source winget --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0) { Write-Host "winget stopped with code $LASTEXITCODE. Install PowerShell 7 from https://github.com/PowerShell/PowerShell/releases/latest and run this script again."; exit 1 }
    # This window still has the old PATH.
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
    $pwsh = Find-Pwsh
    if (-not $pwsh) { Write-Host 'PowerShell 7 is installed. Open a new window and run this script again.'; exit 1 }
}

$arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'Install-Module.ps1'))
if ($CheckOnly) { & $pwsh ($arguments + '-CheckOnly'); exit $LASTEXITCODE }
if ($ModulePath) { $arguments += '-ModulePath', $ModulePath }
& $pwsh $arguments
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host 'Ready. Start PowerShell 7 with: pwsh'
