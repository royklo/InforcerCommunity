# Test-AllCmdlets.ps1
# Loads the InforcerCommunity module and runs each exported cmdlet with safe parameters to verify they execute
# without crashing. Run without an active connection; most Get-* cmdlets will produce an error (expected).
# Usage: from repo root: pwsh -NoProfile -ExecutionPolicy Bypass -File scripts/Test-AllCmdlets.ps1

$ErrorActionPreference = 'Stop'
$scriptDir = Split-Path -Parent $PSCommandPath
$repoRoot = Split-Path -Parent $scriptDir
$modulePath = Join-Path $repoRoot 'module' 'InforcerCommunity.psd1'

if (-not (Test-Path -LiteralPath $modulePath)) {
    Write-Error "Module not found: $modulePath"
    exit 1
}

Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
Import-Module $modulePath -Force
$exported = (Get-Module -Name 'InforcerCommunity').ExportedCommands.Keys

$failed = 0
foreach ($name in $exported) {
    $err = $null
    $out = $null
    try {
        switch ($name) {
            'Disconnect-Inforcer' {
                $out = & $name
            }
            'Connect-Inforcer' {
                $key = ConvertTo-SecureString -String 'dummy' -AsPlainText -Force
                $out = & $name -ApiKey $key -Region uk -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Test-InforcerConnection' {
                $out = & $name -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerTenant' {
                $out = & $name -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerBaseline' {
                $out = & $name -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerTenantPolicies' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerAlignmentDetails' {
                $out = & $name -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerAuditEvent' {
                $out = & $name -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerUser' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'New-InforcerUser' {
                $pw = ConvertTo-SecureString -String 'dummy' -AsPlainText -Force
                $out = & $name -TenantId 1 -DisplayName 'Jo' -UserPrincipalName 'jo@contoso.com' -Password $pw -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Set-InforcerUser' {
                $out = & $name -TenantId 1 -UserId '00000000-0000-0000-0000-000000000000' -Department 'Sales' -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerGroup' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Set-InforcerGroup' {
                $out = & $name -TenantId 1 -Group '00000000-0000-0000-0000-000000000000' -AddMember '00000000-0000-0000-0000-000000000000' -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerSharePointSite' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerBaselinePolicies' {
                $out = & $name -BaselineId '00000000-0000-0000-0000-000000000000' -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerPolicySnapshot' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerTdrThreat' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerTdrIndicator' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerTdrLog' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerTdrAutoContainment' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Set-InforcerTdrAutoContainment' {
                $out = & $name -TenantId 1 -Enabled $false -Confirm:$false -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerRole' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerSecureScore' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerSupportedEventType' {
                $out = & $name -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Export-InforcerTenantDocumentation' {
                $out = & $name -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Compare-InforcerEnvironments' {
                $out = & $name -SourceTenantId 1 -DestinationTenantId 2 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerAssessment' {
                $out = & $name -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Invoke-InforcerAssessment' {
                $out = & $name -TenantId 1 -AssessmentId 'test' -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerReportType' {
                $out = & $name -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Invoke-InforcerReport' {
                $out = & $name -ReportType 'ActiveUserCount' -OutputFormat csv -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Get-InforcerReportRun' {
                $out = & $name -ErrorVariable err -ErrorAction SilentlyContinue
            }
            'Save-InforcerReportOutput' {
                $out = & $name -RunId ([guid]::NewGuid()) -OutputId 'out-1' -ErrorVariable err -ErrorAction SilentlyContinue
            }
            default {
                $out = & $name -ErrorVariable err -ErrorAction SilentlyContinue
            }
        }
        $hasOut = $null -ne $out -and (@($out).Count -ge 0)
        $hasErr = $null -ne $err -and (@($err).Count -gt 0)
        if (-not $hasOut -and -not $hasErr) {
            Write-Warning "$name produced no output and no error (possible silent failure)."
            $failed++
        } else {
            Write-Host "[OK] $name"
        }
    } catch {
        Write-Warning "$name threw: $($_.Exception.Message)"
        $failed++
    }
}

if ($failed -gt 0) {
    Write-Error "$failed cmdlet(s) had issues."
    exit 1
}
Write-Host "All $($exported.Count) cmdlets ran successfully (output or expected error)."
exit 0
