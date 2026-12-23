# Loads InforcerCommunity: the newest version from the PowerShell Gallery (installed for the current user when
# needed), or with -ModulePath a local copy, which installs nothing. Needs PowerShell 7; setup-windows.ps1 and
# setup-mac.sh take care of that. -CheckOnly reports the versions and changes nothing.
param([version]$Minimum = '1.5.0', [string]$Name = 'InforcerCommunity', [string]$ModulePath, [switch]$CheckOnly)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion -lt [version]'7.0') { throw 'PowerShell 7 or later is required: https://aka.ms/powershell' }

if ($ModulePath) {
    $manifest = if (Test-Path -LiteralPath $ModulePath -PathType Container) {
        @("$Name.psd1", "module/$Name.psd1" | ForEach-Object { Join-Path $ModulePath $_ } | Where-Object { Test-Path -LiteralPath $_ })[0]
    } elseif (Test-Path -LiteralPath $ModulePath) { $ModulePath }
    if (-not $manifest) { throw "No $Name.psd1 found in '$ModulePath'." }
    $installed = [version](Import-PowerShellDataFile -LiteralPath $manifest).ModuleVersion
    if ($installed -lt $Minimum) { throw "$Name $Minimum or later is required; the local copy is $installed." }
    Remove-Module $Name -Force -ErrorAction Ignore
    Import-Module $manifest -Force -Global
    Write-Host "$Name $installed is loaded from $manifest."
    return
}

$installed = (Get-Module $Name -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1).Version
$latest = $null
try {
    $latest = if (Get-Command Find-PSResource -ErrorAction Ignore) {
        [version](Find-PSResource $Name -Repository PSGallery -ErrorAction Stop | Select-Object -First 1).Version.ToString()
    } else { [version](Find-Module $Name -Repository PSGallery -ErrorAction Stop).Version }
} catch { Write-Warning "Could not check the PowerShell Gallery: $($_.Exception.Message)" }
if ($CheckOnly) {
    Write-Host "$($Name): installed $(if ($installed) { $installed } else { 'none' }), newest $(if ($latest) { $latest } else { 'unknown' }), needed $Minimum or later"
    if (-not $installed -or $installed -lt $Minimum) { exit 1 }
    exit 0
}
if ($latest -and (-not $installed -or $installed -lt $latest)) {
    if ($latest -lt $Minimum) { throw "$Name $Minimum or later is required, and the newest in the PowerShell Gallery is $latest. Nothing was installed. Use a local copy with -ModulePath." }
    Write-Host "Installing $Name $latest (installed: $(if ($installed) { $installed } else { 'none' }))"
    if (Get-Command Install-PSResource -ErrorAction Ignore) { Install-PSResource $Name -Version "$latest" -Repository PSGallery -Scope CurrentUser -TrustRepository -ErrorAction Stop }
    else { Install-Module $Name -RequiredVersion $latest -Repository PSGallery -Scope CurrentUser -Force -ErrorAction Stop }
    $installed = $latest
}
if (-not $installed -or $installed -lt $Minimum) { throw "$Name $Minimum or later is required; found: $(if ($installed) { $installed } else { 'none' })." }
Remove-Module $Name -Force -ErrorAction Ignore
Import-Module $Name -RequiredVersion $installed -Force -Global -ErrorAction Stop
Write-Host "$Name $installed is loaded$(if (-not $latest) { ' (could not check for a newer version)' })."
