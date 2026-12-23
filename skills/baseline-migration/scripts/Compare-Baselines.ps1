# Signs in, saves a backup of the old side, and writes the comparison as a page and as migration.json. Changes
# nothing in any tenant.
#   pwsh -File Compare-Baselines.ps1 -From 'Old baseline' -To 'New baseline'
# -From and -To: a baseline name or ID, a tenant name or ID, or a backup file.
param(
    [Parameter(Mandatory)][string]$From, [Parameter(Mandatory)][string]$To,
    [ValidateSet('uk', 'eu', 'us', 'anz')][string]$Region = 'uk', [string]$ClientId, [securestring]$ClientSecret,
    [string]$OutputPath = '.', [string]$ModulePath
)
$ErrorActionPreference = 'Stop'
$load = @{}; if ($ModulePath) { $load.ModulePath = $ModulePath }
& (Join-Path $PSScriptRoot 'Install-Module.ps1') @load

$isFile = @{ From = Test-Path -LiteralPath $From -PathType Leaf; To = Test-Path -LiteralPath $To -PathType Leaf }
$baselines = @()
if (-not ($isFile.From -and $isFile.To)) {
    if (-not $ClientId) { $ClientId = Read-Host 'Client ID of the inforcer API client' }
    if (-not $ClientSecret) { $ClientSecret = Read-Host 'Client secret' -AsSecureString }
    $null = Connect-Inforcer -ClientId $ClientId -ClientSecret $ClientSecret -Region $Region
    $baselines = @(Get-InforcerBaseline)
}
$null = New-Item -ItemType Directory -Force -Path $OutputPath
$compare = @{ AgentFile = Join-Path $OutputPath 'migration.json'; OutputPath = $OutputPath; Migration = $true }
foreach ($side in @{ Name = 'From'; Value = $From; Prefix = 'Source' }, @{ Name = 'To'; Value = $To; Prefix = 'Destination' }) {
    if ($isFile[$side.Name]) { $compare["$($side.Prefix)BackupPath"] = $side.Value; continue }
    $match = @($baselines | Where-Object { $_.id -eq $side.Value -or $_.name -eq $side.Value })
    if ($match.Count -gt 1) { throw "'$($side.Value)' is the name of $($match.Count) baselines. Use the ID: $($match.id -join ', ')" }
    if ($match.Count) {
        $compare["$($side.Prefix)BaselineId"] = $match[0].id
        if ($side.Name -eq 'From') { $null = Get-InforcerBaselinePolicies -BaselineId $match[0].id -OutputPath (Join-Path $OutputPath 'backup') }
    } else { $compare["$($side.Prefix)TenantId"] = $side.Value }
}
$page = Compare-InforcerEnvironments @compare
if (-not $page) { throw 'The comparison was not made: see the error above.' }
Write-Host "Page:       $($page.FullName)"
Write-Host "Comparison: $((Resolve-Path -LiteralPath $compare.AgentFile).Path)"
