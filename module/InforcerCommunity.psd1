@{
    RootModule        = 'InforcerCommunity.psm1'
    ModuleVersion     = '1.5.0'
    GUID              = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'
    Author            = 'Roy Klooster'
    Description       = 'Community PowerShell module for the Inforcer API. Created by Roy Klooster. Not owned or officially maintained by Inforcer.'
    PowerShellVersion = '7.0'
    ScriptsToProcess  = @()
    TypesToProcess    = @('InforcerCommunity.Types.ps1xml')
    FormatsToProcess  = @('InforcerCommunity.Format.ps1xml')
    FunctionsToExport = @(
        'Connect-Inforcer'
        'Disconnect-Inforcer'
        'Test-InforcerConnection'
        'Get-InforcerTenant'
        'Get-InforcerBaseline'
        'Get-InforcerTenantPolicies'
        'Get-InforcerPolicySnapshot'
        'Get-InforcerBaselinePolicies'
        'Get-InforcerSharePointSite'
        'Get-InforcerAlignmentDetails'
        'Get-InforcerAuditEvent'
        'Get-InforcerSupportedEventType'
        'Get-InforcerUser'
        'New-InforcerUser'
        'Set-InforcerUser'
        'Get-InforcerGroup'
        'Set-InforcerGroup'
        'Get-InforcerTdrThreat'
        'Get-InforcerTdrIndicator'
        'Get-InforcerTdrLog'
        'Get-InforcerTdrAutoContainment'
        'Set-InforcerTdrAutoContainment'
        'Get-InforcerRole'
        'Get-InforcerSecureScore'
        'Export-InforcerTenantDocumentation'
        'Compare-InforcerEnvironments'
        'Get-InforcerAssessment'
        'Invoke-InforcerAssessment'
        'Get-InforcerReportType'
        'Invoke-InforcerReport'
        'Get-InforcerReportRun'
        'Save-InforcerReportOutput'
    )
    CmdletsToExport   = @()
    VariablesToExport  = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            ProjectUri   = 'https://github.com/royklo/InforcerCommunity'
            LicenseUri   = 'https://github.com/royklo/InforcerCommunity/blob/main/LICENSE'
            ReleaseNotes = 'v1.5.0: Compare-InforcerEnvironments has a new comparison and HTML report: every product, setting by setting, whatever the policies are called. It also compares baselines and backups. The alignment score now covers all products, so it is a different number than before. New: Get-InforcerBaselinePolicies gets and backs up all policies of a baseline. See https://github.com/royklo/InforcerCommunity/blob/main/CHANGELOG.md'
            Tags         = @('Inforcer', 'API', 'Community')
        }
    }
}
