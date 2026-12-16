@{
    RootModule        = 'InforcerCommunity.psm1'
    ModuleVersion     = '1.3.1'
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
            ReleaseNotes = 'v1.3.1: an API error during paging in Get-InforcerTdrThreat, Get-InforcerUser and Get-InforcerGroup now reaches -ErrorVariable and -ErrorAction Stop; the help no longer warns that Get-InforcerUser can show five-minute-old values. See https://github.com/royklo/InforcerCommunity/blob/main/CHANGELOG.md'
            Tags         = @('Inforcer', 'API', 'Community')
        }
    }
}
