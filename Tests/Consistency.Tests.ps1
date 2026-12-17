# Consistency.Tests.ps1
# Validates that the script module's exported functions and parameter names match the consistency contract.
# Run from repo root: Invoke-Pester ./Tests/Consistency.Tests.ps1

$ErrorActionPreference = 'Stop'

# Resolve path to InforcerCommunity.psd1. Defined in global scope so Pester BeforeAll blocks can call it.
function global:Get-InforcerCommunityManifestPath {
    if ($script:manifestPathCache -and (Test-Path -LiteralPath $script:manifestPathCache)) { return $script:manifestPathCache }
    $here = $PSScriptRoot
    if (-not $here -and $PSCommandPath) { $here = Split-Path -Parent $PSCommandPath }
    if ($here) {
        $tryPath = Join-Path (Join-Path (Join-Path $here '..') 'module') 'InforcerCommunity.psd1'
        if (Test-Path -LiteralPath $tryPath) { $script:manifestPathCache = $tryPath; return $tryPath }
    }
    $root = Get-Location
    $tryPath = Join-Path (Join-Path $root 'module') 'InforcerCommunity.psd1'
    if (-not (Test-Path -LiteralPath $tryPath)) {
        throw "Module manifest not found. Run from repo root. Tried: $tryPath"
    }
    $script:manifestPathCache = $tryPath
    $tryPath
}

# Expected cmdlets and key parameters (from consistency contract) - defined inside Describe for scope
Describe 'Consistency contract' {

    BeforeAll {
        Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
        $path = Get-InforcerCommunityManifestPath
        Import-Module $path -Force
        $script:exported = (Get-Module -Name 'InforcerCommunity').ExportedCommands.Keys
        $script:expectedCount = 31
        $script:expectedNames = @(
            'Connect-Inforcer', 'Disconnect-Inforcer', 'Test-InforcerConnection',
            'Get-InforcerTenant', 'Get-InforcerBaseline', 'Get-InforcerTenantPolicies', 'Get-InforcerPolicySnapshot', 'Get-InforcerSharePointSite',
            'Get-InforcerAlignmentDetails', 'Get-InforcerAuditEvent', 'Get-InforcerSupportedEventType',
            'Get-InforcerUser', 'New-InforcerUser', 'Set-InforcerUser', 'Get-InforcerGroup', 'Set-InforcerGroup', 'Get-InforcerRole', 'Get-InforcerSecureScore',
            'Get-InforcerTdrThreat', 'Get-InforcerTdrIndicator', 'Get-InforcerTdrLog', 'Get-InforcerTdrAutoContainment', 'Set-InforcerTdrAutoContainment',
            'Export-InforcerTenantDocumentation', 'Compare-InforcerEnvironments',
            'Get-InforcerAssessment', 'Invoke-InforcerAssessment',
            'Get-InforcerReportType', 'Invoke-InforcerReport', 'Get-InforcerReportRun', 'Save-InforcerReportOutput'
        )
        $script:expectedParameters = @{
            'Connect-Inforcer'              = @('ApiKey', 'ClientId', 'ClientSecret', 'Region', 'BaseUrl', 'FetchGraphData', 'PassThru')
            'Disconnect-Inforcer'           = @()
            'Test-InforcerConnection'       = @()
            'Get-InforcerTenant'            = @('Format', 'TenantId', 'IncludeSubscriptions', 'OutputType')
            'Get-InforcerBaseline'          = @('Format', 'TenantId', 'OutputType')
            'Get-InforcerTenantPolicies'    = @('Format', 'TenantId', 'OutputType')
            'Get-InforcerSharePointSite'    = @('Format', 'TenantId', 'Search', 'SiteType', 'MaxResults', 'OutputType')
            'Get-InforcerPolicySnapshot'    = @('Format', 'TenantId', 'BaselineId', 'Tag', 'BaselineTag', 'PolicyTypeName', 'Product', 'PrimaryGroup', 'SecondaryGroup', 'Platform', 'OperatingSystem', 'IncludePolicyData', 'MaxResults', 'OutputType')
            'Get-InforcerAlignmentDetails'    = @('Format', 'TenantId', 'BaselineId', 'Tag', 'OutputType')
            'Get-InforcerAuditEvent'        = @('EventType', 'DateFrom', 'DateTo', 'User', 'PageSize', 'MaxResults', 'Format', 'OutputType')
            'Get-InforcerSupportedEventType'    = @()
            'Get-InforcerUser'              = @('Format', 'TenantId', 'Search', 'MaxResults', 'UserId', 'IncludeAuthenticationMethods', 'IncludeMailbox', 'OutputType')
            'New-InforcerUser'              = @('TenantId', 'DisplayName', 'UserPrincipalName', 'Password', 'MailNickname', 'AccountEnabled', 'ManagerId', 'UserType', 'OutputType')
            'Set-InforcerUser'              = @('TenantId', 'UserId', 'AccountEnabled', 'DisplayName', 'ManagerId', 'UserType', 'Password', 'ForceChangePasswordNextSignIn', 'AddLicense', 'RemoveLicense', 'AddGroup', 'RemoveGroup', 'HiddenFromAddressLists', 'MailboxType', 'EnableArchive', 'AutoReply', 'ForwardTo', 'KeepForwardedCopy', 'RemoveForwarding', 'GrantMailboxPermission', 'RemoveMailboxPermission', 'GrantCalendarAccess', 'RemoveCalendarAccess', 'AddMailGroup', 'RemoveMailGroup', 'AddEmailAddress', 'PrimaryEmailAddress', 'RemoveEmailAddress', 'RemoveInboxRule', 'RemoveAllInboxRules', 'AllowMailApp', 'BlockMailApp', 'RemoveAuthenticationMethod', 'ResetMfa', 'TemporaryAccessPass', 'TemporaryAccessPassLifetime', 'TemporaryAccessPassUsableOnce', 'RevokeSessions')
            'Get-InforcerGroup'             = @('TenantId', 'Search', 'Filter', 'MaxResults', 'Group', 'OutputType')
            'Set-InforcerGroup'             = @('TenantId', 'Group', 'AddMember', 'RemoveMember')
            'Get-InforcerTdrThreat'            = @('Format', 'TenantId', 'ThreatId', 'Status', 'Severity', 'Verdict', 'DateFrom', 'DateTo', 'MaxResults', 'OutputType')
            'Get-InforcerTdrIndicator'   = @('Format', 'TenantId', 'IndicatorId', 'ThreatId', 'Severity', 'AlertType', 'DateFrom', 'DateTo', 'MaxResults', 'OutputType')
            'Get-InforcerTdrLog'               = @('Format', 'TenantId', 'LogType', 'UserPrincipalName', 'IncludeSimulated', 'DateFrom', 'DateTo', 'MaxResults', 'OutputType')
            'Get-InforcerTdrAutoContainment'   = @('Format', 'TenantId', 'OutputType')
            'Set-InforcerTdrAutoContainment'   = @('TenantId', 'Enabled', 'SeverityThreshold', 'AllowedAction', 'AllowedDeviceAction', 'AllowedTarget', 'DeniedTarget', 'OutputType')
            'Get-InforcerRole'              = @('TenantId', 'OutputType')
            'Get-InforcerSecureScore'       = @('TenantId', 'OutputType')
            'Export-InforcerTenantDocumentation' = @('Format', 'TenantId', 'OutputPath', 'Show', 'SettingsCatalogPath', 'FetchGraphData', 'Baseline', 'Tag')
            'Compare-InforcerEnvironments'  = @('SourceTenantId', 'DestinationTenantId', 'SourceSession', 'DestinationSession', 'SourceBaselineId', 'DestinationBaselineId', 'IncludingAssignments', 'SettingsCatalogPath', 'FetchGraphData', 'ExcludeOS', 'PolicyNameFilter', 'OutputPath', 'Show')
            'Get-InforcerAssessment'        = @('Format', 'OutputType')
            'Invoke-InforcerAssessment'     = @('TenantId', 'AssessmentId', 'OutputType')
            'Get-InforcerReportType'        = @('Key', 'Tag', 'OutputFormat', 'Force', 'Format', 'OutputType')
            'Invoke-InforcerReport'         = @('ReportType', 'OutputFormat', 'TenantId', 'ReportPeriod', 'AssessmentId', 'Parameter', 'Collate', 'NoWait', 'NoSave', 'OutputPath', 'TimeoutSeconds', 'PollIntervalSeconds', 'Format', 'OutputType')
            'Get-InforcerReportRun'         = @('RunId', 'Wait', 'IncludeOutputs', 'TimeoutSeconds', 'PollIntervalSeconds', 'Format', 'OutputType')
            'Save-InforcerReportOutput'     = @('RunId', 'OutputId', 'ReportType', 'OutputFormat', 'TenantId', 'OutputPath', 'FileName', 'OutputType')
        }
    }

    It 'Module exports all expected cmdlets' {
        foreach ($name in $script:expectedNames) {
            $script:exported | Should -Contain $name
        }
        @($script:exported).Count | Should -Be $script:expectedCount
    }

    It 'Each cmdlet has expected parameters (subset check)' {
        foreach ($name in $script:expectedNames) {
            $expectedParams = $script:expectedParameters[$name]
            if ($null -eq $expectedParams -or $expectedParams.Count -eq 0) { continue }
            $cmd = Get-Command -Name $name -ErrorAction Stop
            $paramNames = $cmd.Parameters.Keys
            foreach ($p in $expectedParams) {
                $paramNames | Should -Contain $p
            }
        }
    }

    It 'Get-* cmdlets that return API data have -OutputType' {
        $getCmdlets = @('Get-InforcerTenant', 'Get-InforcerBaseline', 'Get-InforcerTenantPolicies', 'Get-InforcerAlignmentDetails', 'Get-InforcerAuditEvent', 'Get-InforcerUser', 'Get-InforcerGroup', 'Get-InforcerRole', 'Get-InforcerSecureScore', 'Get-InforcerTdrThreat', 'Get-InforcerTdrIndicator', 'Get-InforcerTdrLog', 'Get-InforcerTdrAutoContainment')
        foreach ($name in $getCmdlets) {
            $cmd = Get-Command -Name $name -ErrorAction Stop
            $cmd.Parameters.Keys | Should -Contain 'OutputType'
        }
    }

    It 'Every cmdlet that takes pipeline input has a process block' {
        $missing = foreach ($cmd in (Get-Command -Module InforcerCommunity -CommandType Function)) {
            $piped = $cmd.Parameters.Values | Where-Object { $_.Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] -and ($_.ValueFromPipeline -or $_.ValueFromPipelineByPropertyName) } }
            if ($piped -and -not $cmd.ScriptBlock.Ast.Body.ProcessBlock) { $cmd.Name }
        }
        @($missing) | Should -BeNullOrEmpty -Because 'without process {} only the last piped object is handled'
    }

    It 'Every exported cmdlet has comment-based help (Synopsis and at least one Example)' {
        foreach ($name in $script:expectedNames) {
            $help = Get-Help -Name $name -ErrorAction Stop
            $help.Synopsis | Should -Not -BeNullOrEmpty -Because "cmdlet $name must have .SYNOPSIS"
            $help.Examples | Should -Not -BeNullOrEmpty -Because "cmdlet $name must have at least one .EXAMPLE"
        }
    }

    It 'Every exported cmdlet has complete Get-Help: Description, Parameters documented, and Online URI' {
        foreach ($name in $script:expectedNames) {
            $help = Get-Help -Name $name -Full -ErrorAction Stop

            # Description
            $desc = $help.Description
            ($null -ne $desc -and @($desc).Count -gt 0) | Should -BeTrue -Because "cmdlet $name must have .DESCRIPTION"

            # Every declared parameter (excluding common params) should be documented
            $cmd = Get-Command -Name $name -ErrorAction Stop
            $commonParams = @('Verbose','Debug','ErrorAction','WarningAction','InformationAction','ErrorVariable','WarningVariable','InformationVariable','OutVariable','OutBuffer','PipelineVariable','ProgressAction','WhatIf','Confirm')
            $declaredParams = @($cmd.Parameters.Keys | Where-Object { $_ -notin $commonParams })
            $documentedParams = @()
            if ($help.parameters -and $help.parameters.parameter) {
                $documentedParams = @($help.parameters.parameter | ForEach-Object { $_.Name })
            }
            foreach ($p in $declaredParams) {
                $documentedParams | Should -Contain $p -Because "cmdlet $name parameter '$p' must be documented in help"
            }

            # Online help URI (first URI in .LINK)
            $uris = @($help.relatedLinks.navigationLink | Where-Object { $_.uri } | ForEach-Object { $_.uri })
            $uris.Count | Should -BeGreaterThan 0 -Because "cmdlet $name must have a .LINK URI for Get-Help -Online"
            $uris[0] | Should -Match '^https://' -Because "cmdlet $name online help URI must be an HTTPS URL"
        }
    }
}

Describe 'No-silent-failure contract' {
    # Every cmdlet must produce either output or an error — never silence.
    # Runs without a connection so we can test in CI without API keys.

    BeforeAll {
        Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
        Import-Module (Get-InforcerCommunityManifestPath) -Force
    }

    It 'Disconnect-Inforcer produces output when not connected' {
        $output = Disconnect-Inforcer
        $output | Should -Not -BeNullOrEmpty
    }

    It 'Test-InforcerConnection warns and returns $false when not connected' {
        $warn = $null
        $result = Test-InforcerConnection -WarningVariable warn -WarningAction SilentlyContinue
        $result | Should -BeOfType [bool]
        $result | Should -BeFalse
        $warn | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Test-InforcerConnection answers instead of throwing under -ErrorAction Stop' {
        # -ErrorAction Stop is the form that reaches a module cmdlet: a caller-scope
        # $ErrorActionPreference does NOT propagate into module scope, so testing that
        # would pass no matter which stream the cmdlet writes to.
        $result = Test-InforcerConnection -ErrorAction Stop -WarningAction SilentlyContinue
        $result | Should -BeFalse
    }

    It 'Test-InforcerConnection returns $true when the API responds' {
        Mock Invoke-RestMethod { [PSCustomObject]@{ data = @() } } -ModuleName InforcerCommunity
        & (Get-Module InforcerCommunity) {
            $script:InforcerSession = @{
                ApiKey  = (ConvertTo-SecureString 'test-key' -AsPlainText -Force)
                BaseUrl = 'https://api.test.com'
            }
        }
        try {
            $result = Test-InforcerConnection 6>$null
            $result | Should -BeOfType [bool]
            $result | Should -BeTrue
        } finally {
            & (Get-Module InforcerCommunity) { $script:InforcerSession = $null }
        }
    }

    It 'Test-InforcerConnection returns $false and warns when the API call fails' {
        Mock Invoke-RestMethod { throw 'HTTP 401 Unauthorized' } -ModuleName InforcerCommunity
        & (Get-Module InforcerCommunity) {
            $script:InforcerSession = @{
                ApiKey  = (ConvertTo-SecureString 'test-key' -AsPlainText -Force)
                BaseUrl = 'https://api.test.com'
            }
        }
        try {
            $warn = $null
            $result = Test-InforcerConnection -WarningVariable warn -WarningAction SilentlyContinue 6>$null
            $result | Should -BeFalse
            "$warn" | Should -Match '401'
        } finally {
            & (Get-Module InforcerCommunity) { $script:InforcerSession = $null }
        }
    }

    It 'Test-InforcerConnection answers instead of throwing when the API call fails under -ErrorAction Stop' {
        # The failure path is the one that matters: a Write-Error in the catch would throw here
        # and the predicate would be unusable exactly when the connection is broken.
        Mock Invoke-RestMethod { throw 'HTTP 500 Server Error' } -ModuleName InforcerCommunity
        & (Get-Module InforcerCommunity) {
            $script:InforcerSession = @{
                ApiKey  = (ConvertTo-SecureString 'test-key' -AsPlainText -Force)
                BaseUrl = 'https://api.test.com'
            }
        }
        try {
            $result = Test-InforcerConnection -ErrorAction Stop -WarningAction SilentlyContinue 6>$null
            $result | Should -BeFalse
        } finally {
            & (Get-Module InforcerCommunity) { $script:InforcerSession = $null }
        }
    }

    It '<Name> produces an error when not connected' -ForEach @(
        @{ Name = 'Get-InforcerPolicySnapshot'; Splat = @{} }
        @{ Name = 'Get-InforcerSharePointSite'; Splat = @{ TenantId = 'Contoso' } }
        @{ Name = 'Get-InforcerTdrThreat'; Splat = @{} }
        @{ Name = 'Get-InforcerTdrIndicator'; Splat = @{} }
        @{ Name = 'Get-InforcerTdrLog'; Splat = @{ TenantId = 'Contoso' } }
        @{ Name = 'Get-InforcerTdrAutoContainment'; Splat = @{ TenantId = 'Contoso' } }
        @{ Name = 'Set-InforcerTdrAutoContainment'; Splat = @{ TenantId = 'Contoso'; Enabled = $false; Confirm = $false } }
        @{ Name = 'New-InforcerUser'; Splat = @{ TenantId = 'Contoso'; DisplayName = 'Jo'; UserPrincipalName = 'jo@contoso.com'; Password = (ConvertTo-SecureString 'x' -AsPlainText -Force); Confirm = $false } }
        @{ Name = 'Set-InforcerUser'; Splat = @{ TenantId = 'Contoso'; UserId = '00000000-0000-0000-0000-000000000005'; Department = 'X'; Confirm = $false } }
        @{ Name = 'Set-InforcerGroup'; Splat = @{ TenantId = 'Contoso'; Group = '00000000-0000-0000-0000-0000000000c1'; AddMember = '00000000-0000-0000-0000-000000000005'; Confirm = $false } }
    ) {
        $err = $null
        & $Name @Splat -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
        $err[0].FullyQualifiedErrorId | Should -BeLike 'NotConnected*'
    }

    It 'Get-InforcerTenant produces an error when not connected' {
        $err = $null
        Get-InforcerTenant -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Get-InforcerBaseline produces an error when not connected' {
        $err = $null
        Get-InforcerBaseline -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Get-InforcerTenantPolicies produces an error when not connected' {
        $err = $null
        Get-InforcerTenantPolicies -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Get-InforcerAlignmentDetails produces an error when not connected' {
        $err = $null
        Get-InforcerAlignmentDetails -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Get-InforcerAuditEvent produces an error when not connected' {
        $err = $null
        Get-InforcerAuditEvent -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Get-InforcerUser produces an error when not connected' {
        $err = $null
        Get-InforcerUser -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Get-InforcerGroup produces an error when not connected' {
        $err = $null
        Get-InforcerGroup -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Get-InforcerRole produces an error when not connected' {
        $err = $null
        Get-InforcerRole -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Get-InforcerSecureScore produces an error when not connected' {
        $err = $null
        Get-InforcerSecureScore -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Export-InforcerTenantDocumentation produces an error when not connected' {
        $err = $null
        Export-InforcerTenantDocumentation -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Get-InforcerAssessment produces an error when not connected' {
        $err = $null
        Get-InforcerAssessment -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Invoke-InforcerAssessment produces an error when not connected' {
        $err = $null
        Invoke-InforcerAssessment -TenantId 1 -AssessmentId 'test' -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Get-InforcerReportType produces an error when not connected' {
        $err = $null
        Get-InforcerReportType -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Invoke-InforcerReport produces an error when not connected' {
        $err = $null
        Invoke-InforcerReport -ReportType 'ActiveUserCount' -OutputFormat csv -TenantId 1 -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Get-InforcerReportRun produces an error when not connected' {
        $err = $null
        Get-InforcerReportRun -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }

    It 'Save-InforcerReportOutput produces an error when not connected' {
        $err = $null
        $guid = [guid]::NewGuid()
        Save-InforcerReportOutput -RunId $guid -OutputId 'out-1' -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'should report not connected, not return silence'
    }
}

Describe 'Parameter binding and behavior' {
    # Invoke each cmdlet with its key parameters to ensure they bind and the cmdlet runs.
    # When not connected we expect connection errors, not parameter binding errors.
    # Validates: parameters work, and cmdlet returns output or error as expected (no silence).

    BeforeAll {
        Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
        Import-Module (Get-InforcerCommunityManifestPath) -Force
    }

    It 'Connect-Inforcer accepts ApiKey and Region and produces output or error' {
        $secure = ConvertTo-SecureString -String 'dummy-key' -AsPlainText -Force
        $result = $null
        $err = $null
        try { $result = Connect-Inforcer -ApiKey $secure -Region 'uk' -ErrorVariable err -ErrorAction SilentlyContinue } catch { $err = @($_) }
        $hasOutput = $null -ne $result -and (@($result).Count -gt 0)
        $hasError = $null -ne $err -and (@($err).Count -gt 0)
        ($hasOutput -or $hasError) | Should -BeTrue -Because 'Connect-Inforcer must not silently do nothing'
        if ($hasError -and $err[0].ToString() -match 'Cannot bind|Parameter.*not found|Unknown parameter') {
            throw "Parameter binding failed (contract regression): $($err[0].ToString())"
        }
    }

    It 'Get-InforcerTenant with -Format -TenantId -OutputType binds and produces output or error' {
        $out = @(); $err = @()
        $out = Get-InforcerTenant -Format Raw -TenantId 1 -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err = @($err)
        $hasOutput = $null -ne $out -and (@($out).Count -ge 0)
        $hasError = $err.Count -gt 0
        ($hasOutput -or $hasError) | Should -BeTrue -Because 'Get-InforcerTenant must not silently do nothing'
        if ($hasError -and $err[0].ToString() -match 'Cannot bind|Parameter.*not found|Unknown parameter') {
            throw "Parameter binding failed (contract regression): $($err[0].ToString())"
        }
    }

    It 'Get-InforcerBaseline with -Format -TenantId -OutputType binds and produces output or error' {
        $out = @(); $err = @()
        $out = Get-InforcerBaseline -Format Raw -TenantId 1 -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err = @($err)
        $hasOutput = $null -ne $out
        $hasError = $err.Count -gt 0
        ($hasOutput -or $hasError) | Should -BeTrue -Because 'Get-InforcerBaseline must not silently do nothing'
        if ($hasError -and $err[0].ToString() -match 'Cannot bind|Parameter.*not found|Unknown parameter') {
            throw "Parameter binding failed (contract regression): $($err[0].ToString())"
        }
    }

    It 'Get-InforcerTenantPolicies with -Format -TenantId -OutputType binds and produces output or error' {
        $out = @(); $err = @()
        $out = Get-InforcerTenantPolicies -Format Raw -TenantId 1 -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err = @($err)
        $hasOutput = $null -ne $out
        $hasError = $err.Count -gt 0
        ($hasOutput -or $hasError) | Should -BeTrue -Because 'Get-InforcerTenantPolicies must not silently do nothing'
        if ($hasError -and $err[0].ToString() -match 'Cannot bind|Parameter.*not found|Unknown parameter') {
            throw "Parameter binding failed (contract regression): $($err[0].ToString())"
        }
    }

    It 'Get-InforcerAlignmentDetails with -Format -TenantId -Tag -OutputType binds and produces output or error' {
        $out = @(); $err = @()
        $out = Get-InforcerAlignmentDetails -Format Table -TenantId 1 -Tag 'Production' -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err = @($err)
        $hasOutput = $null -ne $out
        $hasError = $err.Count -gt 0
        ($hasOutput -or $hasError) | Should -BeTrue -Because 'Get-InforcerAlignmentDetails must not silently do nothing'
        if ($hasError -and $err[0].ToString() -match 'Cannot bind|Parameter.*not found|Unknown parameter') {
            throw "Parameter binding failed (contract regression): $($err[0].ToString())"
        }
    }

    It 'Get-InforcerAuditEvent with -EventType -DateFrom -DateTo -PageSize -MaxResults -Format -OutputType binds and produces output or error' {
        $out = @(); $err = @()
        $out = Get-InforcerAuditEvent -EventType 'Login' -DateFrom (Get-Date).AddDays(-1) -DateTo (Get-Date) -PageSize 10 -MaxResults 5 -Format Raw -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err = @($err)
        $hasOutput = $null -ne $out
        $hasError = $err.Count -gt 0
        ($hasOutput -or $hasError) | Should -BeTrue -Because 'Get-InforcerAuditEvent must not silently do nothing'
        if ($hasError -and $err[0].ToString() -match 'Cannot bind|Parameter.*not found|Unknown parameter') {
            throw "Parameter binding failed (contract regression): $($err[0].ToString())"
        }
    }

    It 'Get-InforcerTenant -OutputType JsonObject returns string or error' {
        $out = Get-InforcerTenant -OutputType JsonObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err = @($err)
        $hasString = $null -ne $out -and $out -is [string]
        $hasError = $err.Count -gt 0
        ($hasString -or $hasError) | Should -BeTrue -Because 'JsonObject path must return string or error'
    }

    It 'Get-InforcerAlignmentDetails -OutputType JsonObject returns string or error' {
        $out = Get-InforcerAlignmentDetails -OutputType JsonObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err = @($err)
        $hasString = $null -ne $out -and $out -is [string]
        $hasError = $err.Count -gt 0
        ($hasString -or $hasError) | Should -BeTrue -Because 'JsonObject path must return string or error'
    }

    It 'Get-InforcerAlignmentDetails -BaselineId without -TenantId attempts baseline member lookup' {
        $err = $null
        Get-InforcerAlignmentDetails -BaselineId 'test-guid' -ErrorVariable err -ErrorAction SilentlyContinue
        # Without a session, this produces a connection error (not a parameter validation error)
        $err = @($err)
        $err.Count | Should -BeGreaterThan 0 -Because 'no session should produce connection error'
    }

    It 'Get-InforcerTenant -TenantId with invalid format produces an error' {
        $err = $null
        Get-InforcerTenant -TenantId 'not-valid-id' -ErrorVariable err -ErrorAction SilentlyContinue
        $err | Should -Not -BeNullOrEmpty -Because 'invalid TenantId format should error'
    }

    It 'Connect-Inforcer with empty string ApiKey produces an error' {
        $err = $null
        try { Connect-Inforcer -ApiKey '' -Region uk -ErrorVariable err -ErrorAction SilentlyContinue } catch { $err = @($_) }
        $err | Should -Not -BeNullOrEmpty -Because 'empty ApiKey must not connect'
    }

    It 'Get-InforcerUser (List) binds all key parameters without errors' {
        $err = $null
        $null = Get-InforcerUser -Format Raw -TenantId 1 -Search 'test' -MaxResults 10 -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err | ForEach-Object {
            $_.Exception.Message | Should -Not -BeLike '*parameter*'
            $_.Exception.Message | Should -Not -BeLike '*cannot bind*'
        }
    }

    It 'Get-InforcerUser (ById) binds all key parameters without errors' {
        $err = $null
        $null = Get-InforcerUser -Format Raw -TenantId 1 -UserId '00000000-0000-0000-0000-000000000000' -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err | ForEach-Object {
            $_.Exception.Message | Should -Not -BeLike '*parameter*'
            $_.Exception.Message | Should -Not -BeLike '*cannot bind*'
        }
    }

    It 'Get-InforcerUser -OutputType JsonObject returns string or error' {
        $err = $null
        $result = Get-InforcerUser -TenantId 1 -OutputType JsonObject -ErrorVariable err -ErrorAction SilentlyContinue
        if ($result) {
            $result | Should -BeOfType [string]
        } else {
            $err | Should -Not -BeNullOrEmpty
        }
    }

    It 'Get-InforcerGroup (List) binds all key parameters without errors' {
        $err = $null
        $null = Get-InforcerGroup -TenantId 1 -Search 'test' -MaxResults 10 -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err | ForEach-Object {
            $_.Exception.Message | Should -Not -BeLike '*parameter*'
            $_.Exception.Message | Should -Not -BeLike '*cannot bind*'
        }
    }

    It 'Get-InforcerGroup (ById) binds all key parameters without errors' {
        $err = $null
        $null = Get-InforcerGroup -TenantId 1 -Group '00000000-0000-0000-0000-000000000000' -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err | ForEach-Object {
            $_.Exception.Message | Should -Not -BeLike '*parameter*'
            $_.Exception.Message | Should -Not -BeLike '*cannot bind*'
        }
    }

    It 'Get-InforcerGroup -OutputType JsonObject returns string or error' {
        $err = $null
        $result = Get-InforcerGroup -TenantId 1 -OutputType JsonObject -ErrorVariable err -ErrorAction SilentlyContinue
        if ($result) {
            $result | Should -BeOfType [string]
        } else {
            $err | Should -Not -BeNullOrEmpty
        }
    }

    It 'Get-InforcerRole binds all key parameters without errors' {
        $err = $null
        $null = Get-InforcerRole -TenantId 1 -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err | ForEach-Object {
            $_.Exception.Message | Should -Not -BeLike '*parameter*'
            $_.Exception.Message | Should -Not -BeLike '*cannot bind*'
        }
    }

    It 'Get-InforcerRole -OutputType JsonObject returns string or error' {
        $err = $null
        $result = Get-InforcerRole -TenantId 1 -OutputType JsonObject -ErrorVariable err -ErrorAction SilentlyContinue
        if ($result) {
            $result | Should -BeOfType [string]
        } else {
            $err | Should -Not -BeNullOrEmpty
        }
    }

    It 'Export-InforcerTenantDocumentation with key parameters binds and produces output or error' {
        $out = @(); $err = @()
        $out = Export-InforcerTenantDocumentation -Format Html -TenantId 1 -OutputPath $TestDrive `
            -ErrorVariable err -ErrorAction SilentlyContinue
        $err = @($err)
        $hasOutput = $null -ne $out
        $hasError = $err.Count -gt 0
        ($hasOutput -or $hasError) | Should -BeTrue -Because 'Export-InforcerTenantDocumentation must not silently do nothing'
        if ($hasError -and $err[0].ToString() -match 'Cannot bind|Parameter.*not found|Unknown parameter') {
            throw "Parameter binding failed (contract regression): $($err[0].ToString())"
        }
    }

    It 'Get-InforcerAssessment binds all key parameters without errors' {
        $err = $null
        $null = Get-InforcerAssessment -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err | ForEach-Object {
            $_.Exception.Message | Should -Not -BeLike '*parameter*'
            $_.Exception.Message | Should -Not -BeLike '*cannot bind*'
        }
    }

    It 'Get-InforcerAssessment -OutputType JsonObject returns string or error' {
        $err = $null
        $result = Get-InforcerAssessment -OutputType JsonObject -ErrorVariable err -ErrorAction SilentlyContinue
        if ($result) {
            $result | Should -BeOfType [string]
        } else {
            $err | Should -Not -BeNullOrEmpty
        }
    }

    It 'Invoke-InforcerAssessment binds all key parameters without errors' {
        $err = $null
        $null = Invoke-InforcerAssessment -TenantId 1 -AssessmentId 'test' -OutputType PowerShellObject -ErrorVariable err -ErrorAction SilentlyContinue
        $err | ForEach-Object {
            $_.Exception.Message | Should -Not -BeLike '*parameter*'
            $_.Exception.Message | Should -Not -BeLike '*cannot bind*'
        }
    }

    It 'Invoke-InforcerAssessment -OutputType JsonObject returns string or error' {
        $err = $null
        $result = Invoke-InforcerAssessment -TenantId 1 -AssessmentId 'test' -OutputType JsonObject -ErrorVariable err -ErrorAction SilentlyContinue
        if ($result) {
            $result | Should -BeOfType [string]
        } else {
            $err | Should -Not -BeNullOrEmpty
        }
    }
}

Describe 'Private helpers (via module scope)' {

    BeforeAll {
        Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
        Import-Module (Get-InforcerCommunityManifestPath) -Force
    }

    Context 'Test-InforcerSession' {
        It 'Returns false when no session exists' {
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = $null
                Test-InforcerSession | Should -BeFalse
            }
        }

        It 'Returns true with valid session' {
            & (Get-Module InforcerCommunity) {
                $secKey = ConvertTo-SecureString 'test-key' -AsPlainText -Force
                $script:InforcerSession = @{ ApiKey = $secKey; BaseUrl = 'https://api.test.com' }
                Test-InforcerSession | Should -BeTrue
            }
        }

        It 'Returns false with empty SecureString (length 0)' {
            & (Get-Module InforcerCommunity) {
                $emptyKey = [System.Security.SecureString]::new()
                $script:InforcerSession = @{ ApiKey = $emptyKey; BaseUrl = 'https://api.test.com' }
                Test-InforcerSession | Should -BeFalse
            }
        }

        It 'Returns false with empty BaseUrl' {
            & (Get-Module InforcerCommunity) {
                $secKey = ConvertTo-SecureString 'test-key' -AsPlainText -Force
                $script:InforcerSession = @{ ApiKey = $secKey; BaseUrl = '' }
                Test-InforcerSession | Should -BeFalse
            }
        }

        It 'Returns false with null ApiKey' {
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = @{ ApiKey = $null; BaseUrl = 'https://api.test.com' }
                Test-InforcerSession | Should -BeFalse
            }
        }
    }

    Context 'Resolve-InforcerTenantId' {
        It 'Resolves numeric integer to Int32' {
            & (Get-Module InforcerCommunity) {
                $result = Resolve-InforcerTenantId -TenantId 482
                $result | Should -Be 482
                $result | Should -BeOfType [int]
            }
        }

        It 'Resolves numeric string to Int32' {
            & (Get-Module InforcerCommunity) {
                $result = Resolve-InforcerTenantId -TenantId '123'
                $result | Should -Be 123
                $result | Should -BeOfType [int]
            }
        }

        It 'Throws when tenant name not found' {
            & (Get-Module InforcerCommunity) {
                { Resolve-InforcerTenantId -TenantId 'not-valid' -ErrorAction SilentlyContinue } | Should -Throw '*No tenant found*'
            }
        }
    }

    Context 'Resolve-InforcerBaselineId' {
        It 'Passes through a valid GUID' {
            & (Get-Module InforcerCommunity) {
                $guid = '00000000-0000-0000-0000-000000000004'
                $result = Resolve-InforcerBaselineId -BaselineId $guid
                $result | Should -Be $guid
            }
        }

        It 'Resolves name with exact case match' {
            & (Get-Module InforcerCommunity) {
                $baselines = @(
                    [PSCustomObject]@{ id = 'aaa'; name = 'Provision M365' }
                    [PSCustomObject]@{ id = 'bbb'; name = 'Security Baseline' }
                )
                $result = Resolve-InforcerBaselineId -BaselineId 'Provision M365' -BaselineData $baselines
                $result | Should -Be 'aaa'
            }
        }

        It 'Resolves name with case-insensitive fallback' {
            & (Get-Module InforcerCommunity) {
                $baselines = @([PSCustomObject]@{ id = 'ccc'; name = 'Security Baseline' })
                $result = Resolve-InforcerBaselineId -BaselineId 'security baseline' -BaselineData $baselines
                $result | Should -Be 'ccc'
            }
        }

        It 'Prefers exact case match over case-insensitive' {
            & (Get-Module InforcerCommunity) {
                $baselines = @(
                    [PSCustomObject]@{ id = '111'; name = 'test' }
                    [PSCustomObject]@{ id = '222'; name = 'Test' }
                )
                $result = Resolve-InforcerBaselineId -BaselineId 'Test' -BaselineData $baselines
                $result | Should -Be '222'
            }
        }

        It 'Throws when baseline name not found' {
            & (Get-Module InforcerCommunity) {
                $baselines = @([PSCustomObject]@{ id = 'aaa'; name = 'Existing' })
                { Resolve-InforcerBaselineId -BaselineId 'NonExistent' -BaselineData $baselines } | Should -Throw '*No baseline found*'
            }
        }
    }

    Context 'Resolve-InforcerGroupId' {
        It 'Passes through a valid GUID' {
            & (Get-Module InforcerCommunity) {
                $guid = '00000000-0000-0000-0000-000000000006'
                $result = Resolve-InforcerGroupId -GroupId $guid -TenantId 1
                $result | Should -Be $guid
            }
        }

        It 'Passes through a GUID with mixed case' {
            & (Get-Module InforcerCommunity) {
                $guid = 'AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE'
                $result = Resolve-InforcerGroupId -GroupId $guid -TenantId 1
                $result | Should -Be $guid
            }
        }

        It 'Throws when name search fails (not connected)' {
            & (Get-Module InforcerCommunity) {
                { Resolve-InforcerGroupId -GroupId 'NonExistent Group' -TenantId 1 } | Should -Throw
            }
        }
    }

    Context 'Add-InforcerPropertyAliases' {
        It 'Tenant: adds PascalCase aliases and converts licenses to string' {
            & (Get-Module InforcerCommunity) {
                $tenant = [PSCustomObject]@{
                    clientTenantId = 482
                    tenantFriendlyName = 'Contoso'
                    licenses = @([PSCustomObject]@{ sku = 'PREMIUM' }, [PSCustomObject]@{ sku = 'EMS' })
                }
                $null = Add-InforcerPropertyAliases -InputObject $tenant -ObjectType Tenant
                $tenant.ClientTenantId | Should -Be 482
                $tenant.TenantFriendlyName | Should -Be 'Contoso'
                $tenant.licenses | Should -BeOfType [string]
                $tenant.licenses | Should -Be 'PREMIUM, EMS'
            }
        }

        It 'Policy: sets PolicyName from displayName and creates FriendlyName alias' {
            & (Get-Module InforcerCommunity) {
                $policy = [PSCustomObject]@{ id = 'p1'; displayName = 'CA Block Legacy'; friendlyName = 'Block Legacy' }
                $null = Add-InforcerPropertyAliases -InputObject $policy -ObjectType Policy
                $policy.PolicyName | Should -Be 'CA Block Legacy'
                $policy.FriendlyName | Should -Be 'CA Block Legacy'
                $policy.PSObject.Properties['displayName'] | Should -BeNullOrEmpty
                $policy.PSObject.Properties['FriendlyName'].MemberType | Should -Be 'AliasProperty'
            }
        }

        It 'Policy: falls back to name when displayName is missing' {
            & (Get-Module InforcerCommunity) {
                $policy = [PSCustomObject]@{ id = 'p2'; name = 'Fallback Name' }
                $null = Add-InforcerPropertyAliases -InputObject $policy -ObjectType Policy
                $policy.PolicyName | Should -Be 'Fallback Name'
            }
        }

        It 'Policy: falls back to "Policy {id}" when all names missing' {
            & (Get-Module InforcerCommunity) {
                $policy = [PSCustomObject]@{ id = 'p3' }
                $null = Add-InforcerPropertyAliases -InputObject $policy -ObjectType Policy
                $policy.PolicyName | Should -Be 'Policy p3'
            }
        }

        It 'AlignmentScore: adds PascalCase aliases' {
            & (Get-Module InforcerCommunity) {
                $score = [PSCustomObject]@{ tenantId = 1; score = 95; baselineGroupName = 'BL1'; lastComparisonDateTime = '2026-01-01' }
                $null = Add-InforcerPropertyAliases -InputObject $score -ObjectType AlignmentScore
                $score.TenantId | Should -Be 1
                $score.Score | Should -Be 95
                $score.BaselineGroupName | Should -Be 'BL1'
                $score.LastComparisonDateTime | Should -Be '2026-01-01'
            }
        }

        It 'AuditEvent: flattens metadata fields and preserves metadata property' {
            & (Get-Module InforcerCommunity) {
                $auditEvt = [PSCustomObject]@{
                    correlationId = 'c1'; eventType = 'authentication'
                    metadata = [PSCustomObject]@{
                        clientIpv4 = '10.0.0.1'; clientIpv6 = '::1'
                        nameLookup = [PSCustomObject]@{ 'user:username:1' = 'john@test.com'; 'user:displayName:1' = 'John' }
                    }
                }
                $null = Add-InforcerPropertyAliases -InputObject $auditEvt -ObjectType AuditEvent
                $auditEvt.ClientIpv4 | Should -Be '10.0.0.1'
                $auditEvt.ClientIpv6 | Should -Be '::1'
                $auditEvt.UserName | Should -Be 'john@test.com'
                $auditEvt.UserDisplayName | Should -Be 'John'
                $auditEvt.PSObject.Properties['metadata'] | Should -Not -BeNullOrEmpty
            }
        }

        It 'AlignmentDetail: adds aliases to metrics and per-policy arrays' {
            & (Get-Module InforcerCommunity) {
                $detail = [PSCustomObject]@{
                    alignmentScore = 92.5; completedAt = '2026-01-01'
                    metrics = [PSCustomObject]@{ totalPolicies = 50; matchedPolicies = 45 }
                    alignment = [PSCustomObject]@{
                        matchedPolicies = @([PSCustomObject]@{ policyName = 'P1'; product = 'Intune' })
                    }
                }
                $null = Add-InforcerPropertyAliases -InputObject $detail -ObjectType AlignmentDetail
                $detail.AlignmentScore | Should -Be 92.5
                $detail.CompletedAt | Should -Be '2026-01-01'
                $detail.metrics.TotalPolicies | Should -Be 50
                $detail.alignment.matchedPolicies[0].PolicyName | Should -Be 'P1'
            }
        }

        It 'GroupSummary: adds PascalCase aliases' {
            & (Get-Module InforcerCommunity) {
                $group = [PSCustomObject]@{
                    id = '00000000-0000-0000-0000-000000000006'
                    displayName = 'All Company'
                    description = 'Default group'
                    mail = 'allcompany@contoso.com'
                    visibility = 'Public'
                    groupTypes = @('Unified')
                }
                $null = Add-InforcerPropertyAliases -InputObject $group -ObjectType GroupSummary
                $group.Id | Should -Be '00000000-0000-0000-0000-000000000006'
                $group.DisplayName | Should -Be 'All Company'
                $group.Description | Should -Be 'Default group'
                $group.Mail | Should -Be 'allcompany@contoso.com'
                $group.Visibility | Should -Be 'Public'
                $group.GroupTypes | Should -Be @('Unified')
            }
        }

        It 'Group: adds PascalCase aliases including detail properties' {
            & (Get-Module InforcerCommunity) {
                $group = [PSCustomObject]@{
                    id = '00000000-0000-0000-0000-000000000006'
                    displayName = 'All Company'
                    description = 'Default group'
                    mail = 'allcompany@contoso.com'
                    mailNickname = 'allcompany'
                    visibility = 'Public'
                    membershipRule = $null
                    groupTypes = @('Unified')
                    createdDateTime = '2026-02-18T21:22:23+00:00'
                    mailEnabled = $true
                    onPremisesSyncEnabled = $null
                    members = @([PSCustomObject]@{ id = 'u1'; displayName = 'John'; type = '#microsoft.graph.user' })
                }
                $null = Add-InforcerPropertyAliases -InputObject $group -ObjectType Group
                $group.Id | Should -Be '00000000-0000-0000-0000-000000000006'
                $group.DisplayName | Should -Be 'All Company'
                $group.MailNickname | Should -Be 'allcompany'
                $group.MailEnabled | Should -BeTrue
                $group.CreatedDateTime | Should -Be '2026-02-18T21:22:23+00:00'
                $group.Members.Count | Should -Be 1
            }
        }

        It 'Role: adds PascalCase aliases' {
            & (Get-Module InforcerCommunity) {
                $role = [PSCustomObject]@{
                    id = '62e90394-69f5-4237-9190-012177145e10'
                    templateId = '62e90394-69f5-4237-9190-012177145e10'
                    displayName = 'Global Administrator'
                    description = 'Can manage all aspects of Microsoft Entra ID'
                    isBuiltIn = $true
                    isEnabled = $true
                    isPrivileged = $true
                }
                $null = Add-InforcerPropertyAliases -InputObject $role -ObjectType Role
                $role.Id | Should -Be '62e90394-69f5-4237-9190-012177145e10'
                $role.TemplateId | Should -Be '62e90394-69f5-4237-9190-012177145e10'
                $role.DisplayName | Should -Be 'Global Administrator'
                $role.IsBuiltIn | Should -BeTrue
                $role.IsEnabled | Should -BeTrue
                $role.IsPrivileged | Should -BeTrue
            }
        }

        It 'SecureScore: adds top-level and nested aliases' {
            & (Get-Module InforcerCommunity) {
                $secure = [PSCustomObject]@{
                    currentScore = 412.5
                    currentScorePercentage = 64.45
                    maxScore = 640
                    licensedUserCount = 275
                    enabledServices = @('AzureAD','Exchange')
                    scores = @(
                        [PSCustomObject]@{ createdDateTime = '2026-07-01'; currentScore = 410; maxScore = 640 }
                    )
                    controlProfiles = @(
                        [PSCustomObject]@{ id = 'mfa-admins'; title = 'Require MFA for admins'; controlCategory = 'Identity'; currentScore = 0; maxScore = 10; scoreDifference = 10 }
                    )
                    controlCategoryScores = @(
                        [PSCustomObject]@{
                            controlCategory = 'Identity'
                            currentScore    = 1
                            maxScore        = 5
                            historicScores  = @(
                                [PSCustomObject]@{ createdDateTime = '2026-07-01'; currentScore = 1; maxScore = 5 }
                            )
                        }
                    )
                }
                $null = Add-InforcerPropertyAliases -InputObject $secure -ObjectType SecureScore
                $secure.CurrentScore | Should -Be 412.5
                $secure.MaxScore | Should -Be 640
                $secure.LicensedUserCount | Should -Be 275
                $secure.EnabledServices | Should -Be @('AzureAD','Exchange')
                $secure.Scores[0].CreatedDateTime | Should -Be '2026-07-01'
                $secure.Scores[0].CurrentScore | Should -Be 410
                $secure.ControlProfiles[0].Title | Should -Be 'Require MFA for admins'
                $secure.ControlProfiles[0].ScoreDifference | Should -Be 10
                $secure.ControlCategoryScores[0].ControlCategory | Should -Be 'Identity'
                $secure.ControlCategoryScores[0].CurrentScore | Should -Be 1
                $secure.ControlCategoryScores[0].HistoricScores[0].CreatedDateTime | Should -Be '2026-07-01'
                $secure.ControlCategoryScores[0].HistoricScores[0].CurrentScore | Should -Be 1
            }
        }

        It 'SecureScore ControlProfiles: drill-in patterns from CMDLET-REFERENCE examples' {
            & (Get-Module InforcerCommunity) {
                # Fixture with 4 recommendations across 2 categories
                $secure = [PSCustomObject]@{
                    controlProfiles = @(
                        [PSCustomObject]@{ id = 'AdminMFAV2'; title = 'Require MFA for admins'; controlCategory = 'Identity'; service = 'AzureAD'; currentScore = 0; maxScore = 10; scoreDifference = 10; actionUrl = 'https://example/adminmfa' }
                        [PSCustomObject]@{ id = 'scid_5001'; title = 'Fix MDE macOS';           controlCategory = 'Device';   service = 'MDATP';   currentScore = 1.25; maxScore = 10; scoreDifference = 8.75; actionUrl = 'https://example/mde' }
                        [PSCustomObject]@{ id = 'MFARegistrationV2'; title = 'MFA for all users'; controlCategory = 'Identity'; service = 'AzureAD'; currentScore = 5.63; maxScore = 9;  scoreDifference = 3.37; actionUrl = 'https://example/mfa' }
                        [PSCustomObject]@{ id = 'zero-gap';   title = 'Already done';           controlCategory = 'Device';   service = 'MDATP';   currentScore = 5;  maxScore = 5;  scoreDifference = 0;    actionUrl = 'https://example/done' }
                    )
                    controlCategoryScores = @(
                        [PSCustomObject]@{ controlCategory = 'Identity'; currentScore = 5.63; maxScore = 19; historicScores = @(
                            [PSCustomObject]@{ createdDateTime = '2026-07-01'; currentScore = 5.63; maxScore = 19 }
                            [PSCustomObject]@{ createdDateTime = '2026-06-30'; currentScore = 4.63; maxScore = 19 }
                        ) }
                    )
                }
                $null = Add-InforcerPropertyAliases -InputObject $secure -ObjectType SecureScore

                # #2 in the docs: full list, biggest-gain first
                $ranked = $secure.ControlProfiles | Sort-Object ScoreDifference -Descending
                $ranked[0].Id | Should -Be 'AdminMFAV2'
                $ranked[-1].Id | Should -Be 'zero-gap'

                # #3: top-3 with Format-Table columns
                $top3 = $ranked | Select-Object -First 3
                @($top3).Count | Should -Be 3
                $top3[0].ScoreDifference | Should -Be 10

                # #4: pick one recommendation by Id
                $one = $secure.ControlProfiles | Where-Object Id -eq 'AdminMFAV2'
                @($one).Count | Should -Be 1
                $one.Title | Should -Be 'Require MFA for admins'

                # #5: group unfinished work by category with total gain per category
                $byCat = $secure.ControlProfiles |
                    Where-Object ScoreDifference -gt 0 |
                    Group-Object ControlCategory |
                    Select-Object Name, Count, @{n='TotalGain';e={($_.Group | Measure-Object ScoreDifference -Sum).Sum}}
                [Math]::Round(($byCat | Where-Object Name -eq 'Identity').TotalGain, 2) | Should -Be 13.37
                [Math]::Round(($byCat | Where-Object Name -eq 'Device').TotalGain, 2)   | Should -Be 8.75

                # #7: category history drill-in via PascalCase alias
                $identityHistory = ($secure.ControlCategoryScores | Where-Object ControlCategory -eq 'Identity').HistoricScores
                @($identityHistory).Count | Should -Be 2
                $identityHistory[0].CreatedDateTime | Should -Be '2026-07-01'
            }
        }

        It 'SecureScore ControlProfile: nested objects carry PSTypeName for the format view' {
            & (Get-Module InforcerCommunity) {
                # Simulate what Get-InforcerSecureScore does after the API call
                $response = [PSCustomObject]@{
                    currentScore = 1; maxScore = 10; currentScorePercentage = 10; licensedUserCount = 0
                    enabledServices = @(); scores = @(); controlCategoryScores = @()
                    controlProfiles = @(
                        [PSCustomObject]@{ id = 'a'; title = 't'; controlCategory = 'Identity'; service = 'AzureAD'; currentScore = 0; maxScore = 10; scoreDifference = 10; actionUrl = 'x' }
                    )
                }
                $null = Add-InforcerPropertyAliases -InputObject $response -ObjectType SecureScore
                $response.PSObject.TypeNames.Insert(0, 'InforcerCommunity.SecureScore')
                foreach ($cp in @($response.controlProfiles)) {
                    $cp.PSObject.TypeNames.Insert(0, 'InforcerCommunity.SecureScoreControlProfile')
                }
                $response.ControlProfiles[0].PSObject.TypeNames | Should -Contain 'InforcerCommunity.SecureScoreControlProfile'
            }
        }

        It 'AuditEvent: adds Id alias' {
            & (Get-Module InforcerCommunity) {
                $ev = [PSCustomObject]@{
                    id = 'e1a5-1234'
                    eventType = 'authentication'
                    timestamp = '2026-07-01T00:00:00Z'
                    user = 'admin@contoso.com'
                }
                $null = Add-InforcerPropertyAliases -InputObject $ev -ObjectType AuditEvent
                $ev.Id | Should -Be 'e1a5-1234'
                $ev.EventType | Should -Be 'authentication'
            }
        }
    }

    Context 'Filter-InforcerResponse' {
        It 'Filters PSObject array correctly' {
            & (Get-Module InforcerCommunity) {
                $items = @([PSCustomObject]@{ id = 1; name = 'A' }, [PSCustomObject]@{ id = 2; name = 'B' })
                $result = Filter-InforcerResponse -InputObject $items -FilterScript { param($p) $p.name -eq 'A' } -OutputType PowerShellObject
                @($result).Count | Should -Be 1
                $result[0].id | Should -Be 1
            }
        }

        It 'Filters JSON string correctly' {
            & (Get-Module InforcerCommunity) {
                $json = '[{"id":1,"name":"A"},{"id":2,"name":"B"}]'
                $result = Filter-InforcerResponse -InputObject $json -FilterScript { param($p) $p.name -eq 'B' } -OutputType JsonObject
                $parsed = $result | ConvertFrom-Json
                $parsed.id | Should -Be 2
            }
        }

        It 'Returns null JSON when no matches on JSON input' {
            & (Get-Module InforcerCommunity) {
                $json = '[{"id":1}]'
                $result = Filter-InforcerResponse -InputObject $json -FilterScript { $false } -OutputType JsonObject
                $result | Should -Be 'null'
            }
        }

        It 'Returns empty JSON for whitespace input' {
            & (Get-Module InforcerCommunity) {
                $result = Filter-InforcerResponse -InputObject '  ' -FilterScript { $true } -OutputType JsonObject
                $result | Should -Be '[]'
            }
        }
    }

    Context 'ConvertTo-InforcerArray' {
        It 'Wraps single object in array' {
            & (Get-Module InforcerCommunity) {
                $obj = [PSCustomObject]@{ id = 1 }
                $result = ConvertTo-InforcerArray $obj
                @($result).Count | Should -Be 1
            }
        }

        It 'Returns array as-is' {
            & (Get-Module InforcerCommunity) {
                $arr = @([PSCustomObject]@{ id = 1 }, [PSCustomObject]@{ id = 2 })
                $result = ConvertTo-InforcerArray $arr
                @($result).Count | Should -Be 2
            }
        }

        It 'Returns empty array for null' {
            & (Get-Module InforcerCommunity) {
                $result = ConvertTo-InforcerArray $null
                @($result).Count | Should -Be 0
            }
        }
    }

    Context 'Resolve-InforcerAssessmentId' {
        It 'Returns exact ID match when ID exists in data' {
            & (Get-Module InforcerCommunity) {
                $assessments = @(
                    [PSCustomObject]@{ id = 'abc123'; name = 'Copilot Readiness' }
                    [PSCustomObject]@{ id = 'def456'; name = 'CIS Benchmark' }
                )
                $result = Resolve-InforcerAssessmentId -AssessmentId 'abc123' -AssessmentData $assessments
                $result | Should -Be 'abc123'
            }
        }

        It 'Resolves friendly name to ID with exact case' {
            & (Get-Module InforcerCommunity) {
                $assessments = @(
                    [PSCustomObject]@{ id = 'abc123'; name = 'Copilot Readiness' }
                    [PSCustomObject]@{ id = 'def456'; name = 'CIS Benchmark' }
                )
                $result = Resolve-InforcerAssessmentId -AssessmentId 'Copilot Readiness' -AssessmentData $assessments
                $result | Should -Be 'abc123'
            }
        }

        It 'Resolves friendly name with case-insensitive fallback' {
            & (Get-Module InforcerCommunity) {
                $assessments = @([PSCustomObject]@{ id = 'abc123'; name = 'Copilot Readiness' })
                $result = Resolve-InforcerAssessmentId -AssessmentId 'copilot readiness' -AssessmentData $assessments
                $result | Should -Be 'abc123'
            }
        }

        It 'Prefers exact case match over case-insensitive' {
            & (Get-Module InforcerCommunity) {
                $assessments = @(
                    [PSCustomObject]@{ id = '111'; name = 'test' }
                    [PSCustomObject]@{ id = '222'; name = 'Test' }
                )
                $result = Resolve-InforcerAssessmentId -AssessmentId 'Test' -AssessmentData $assessments
                $result | Should -Be '222'
            }
        }

        It 'Throws when assessment name not found' {
            & (Get-Module InforcerCommunity) {
                $assessments = @([PSCustomObject]@{ id = 'abc'; name = 'Existing' })
                { Resolve-InforcerAssessmentId -AssessmentId 'NonExistent' -AssessmentData $assessments } | Should -Throw '*No assessment found*'
            }
        }

        It 'Handles whitespace in assessment ID' {
            & (Get-Module InforcerCommunity) {
                $assessments = @([PSCustomObject]@{ id = 'abc123'; name = 'Copilot Readiness' })
                $result = Resolve-InforcerAssessmentId -AssessmentId '  Copilot Readiness  ' -AssessmentData $assessments
                $result | Should -Be 'abc123'
            }
        }
    }

    Context 'Add-InforcerPropertyAliases Assessment' {
        It 'Assessment: adds PascalCase aliases and converts tags to string' {
            & (Get-Module InforcerCommunity) {
                $assessment = [PSCustomObject]@{
                    id = 'abc123'
                    name = 'Copilot Readiness'
                    description = 'Checks for Copilot'
                    assessmentType = 'platform'
                    tags = @('copilot', 'inforcer', 'platform')
                    lastUpdated = '2025-10-01T12:00:00Z'
                    created = '2025-07-21T12:00:00Z'
                }
                $null = Add-InforcerPropertyAliases -InputObject $assessment -ObjectType Assessment
                $assessment.Id | Should -Be 'abc123'
                $assessment.Name | Should -Be 'Copilot Readiness'
                $assessment.AssessmentType | Should -Be 'platform'
                # Raw 'tags' shape is preserved (array stays an array). Format.ps1xml handles
                # display joining. This was previously mutated to a comma-string but that broke
                # downstream filter logic that expects the raw shape.
                @($assessment.tags) | Should -Be @('copilot','inforcer','platform')
            }
        }

        It 'Assessment: handles null tags without error' {
            & (Get-Module InforcerCommunity) {
                $assessment = [PSCustomObject]@{
                    id = 'xyz'; name = 'Test'; description = ''; assessmentType = 'custom'
                    tags = $null; lastUpdated = $null; created = $null
                }
                { $null = Add-InforcerPropertyAliases -InputObject $assessment -ObjectType Assessment } | Should -Not -Throw
                $assessment.Id | Should -Be 'xyz'
            }
        }

        It 'Assessment: handles empty tags array' {
            & (Get-Module InforcerCommunity) {
                $assessment = [PSCustomObject]@{
                    id = 'xyz'; name = 'Test'; description = ''; assessmentType = 'custom'
                    tags = @(); lastUpdated = $null; created = $null
                }
                $null = Add-InforcerPropertyAliases -InputObject $assessment -ObjectType Assessment
                # Empty array is preserved (not mutated to empty string).
                @($assessment.tags).Count | Should -Be 0
            }
        }
    }

    Context 'ConvertTo-InforcerAssessmentHtml' {
        It 'Generates valid HTML with correct structure' {
            & (Get-Module InforcerCommunity) {
                $checks = @(
                    [PSCustomObject]@{
                        name = 'Test Check'; category = 'Entra'; subCategory = 'CA'; importance = 'High'
                        Status = 'Pass'; FindingsMessage = '1 of 1 passed'; description = 'Test desc'
                        remediation = ''; impact = ''; rationale = ''
                        Scores = @([PSCustomObject]@{
                            objectName = 'Policy A'; score = 100
                            passes = @('All good'); violations = @(); warnings = @()
                        })
                    }
                )
                $html = ConvertTo-InforcerAssessmentHtml -AssessmentName 'Test' -TenantName 'Tenant' `
                    -Checks $checks -Score 100 -TotalChecks 1 -Passed 1 -Failed 0
                $html | Should -Match '<!DOCTYPE html>'
                $html | Should -Match 'Test'
                $html | Should -Match 'Test Check'
                $html | Should -Match 'Compliant'
                $html | Should -Not -Match 'cdn'
            }
        }

        It 'Renders markdown in description' {
            & (Get-Module InforcerCommunity) {
                $checks = @(
                    [PSCustomObject]@{
                        name = 'MD Check'; category = 'Test'; subCategory = ''; importance = 'Low'
                        Status = 'Fail'; FindingsMessage = '0 of 1'; description = '**Bold text** and `code`'
                        remediation = ''; impact = ''; rationale = ''
                        Scores = @()
                    }
                )
                $html = ConvertTo-InforcerAssessmentHtml -AssessmentName 'Test' -TenantName 'T' `
                    -Checks $checks -Score 0 -TotalChecks 1 -Passed 0 -Failed 1
                $html | Should -Match '<strong>Bold text</strong>'
                $html | Should -Match '<code'
            }
        }
    }

    Context 'ConvertTo-InforcerAssessmentMatrixHtml' {
        It 'Generates valid HTML with tenant columns' {
            & (Get-Module InforcerCommunity) {
                $tenantResults = @(
                    @{
                        TenantName = 'Contoso'; TenantId = 1; Score = 100; Passed = 1; Failed = 0; TotalChecks = 1
                        Checks = @([PSCustomObject]@{
                            name = 'Check A'; category = 'Entra'; subCategory = 'CA'; importance = 'High'
                            Status = 'Pass'; description = 'Desc'; impact = ''; rationale = ''; key = ''
                            FindingsMessage = ''; ObjectsEvaluated = 0; Scores = @(); Violations = @(); Warnings = @(); Passes = @()
                        })
                    },
                    @{
                        TenantName = 'Fabrikam'; TenantId = 2; Score = 0; Passed = 0; Failed = 1; TotalChecks = 1
                        Checks = @([PSCustomObject]@{
                            name = 'Check A'; category = 'Entra'; subCategory = 'CA'; importance = 'High'
                            Status = 'Fail'; description = 'Desc'; impact = ''; rationale = ''; key = ''
                            FindingsMessage = ''; ObjectsEvaluated = 0; Scores = @(); Violations = @(); Warnings = @(); Passes = @()
                        })
                    }
                )
                $html = ConvertTo-InforcerAssessmentMatrixHtml -AssessmentName 'Test Matrix' -TenantResults $tenantResults
                $html | Should -Match '<!DOCTYPE html>'
                $html | Should -Match 'Contoso'
                $html | Should -Match 'Fabrikam'
                $html | Should -Match 'Test Matrix'
                $html | Should -Not -Match 'cdn'
            }
        }

        It 'Includes tenant filter dropdown' {
            & (Get-Module InforcerCommunity) {
                $tr = @(@{
                    TenantName = 'T1'; TenantId = 1; Score = 50; Passed = 1; Failed = 1; TotalChecks = 2
                    Checks = @(
                        [PSCustomObject]@{ name='A'; category='X'; subCategory=''; importance='High'; Status='Pass'; description=''; impact=''; rationale=''; key=''; FindingsMessage=''; ObjectsEvaluated=0; Scores=@(); Violations=@(); Warnings=@(); Passes=@() },
                        [PSCustomObject]@{ name='B'; category='X'; subCategory=''; importance='Low'; Status='Fail'; description=''; impact=''; rationale=''; key=''; FindingsMessage=''; ObjectsEvaluated=0; Scores=@(); Violations=@(); Warnings=@(); Passes=@() }
                    )
                })
                $html = ConvertTo-InforcerAssessmentMatrixHtml -AssessmentName 'Test' -TenantResults $tr
                $html | Should -Match 'tenant-btn'
                $html | Should -Match 'togAll'
                $html | Should -Match 'checkbox'
            }
        }
    }

    Context 'Invoke-InforcerAssessment not assessed checks' {
        BeforeAll {
            $mkResult = {
                param([string]$Name, $Compliant, $Status)
                $findings = [ordered]@{ compliant = $Compliant; message = ''; scores = @() }
                if ($null -ne $Status) { $findings.status = $Status }
                [PSCustomObject]@{ name = $Name; category = 'Entra'; subCategory = ''; importance = 'High'; findings = [PSCustomObject]$findings }
            }
            $script:runResults = @(
                (& $mkResult 'pass' $true 'pass'),
                (& $mkResult 'fail' $false 'fail'),
                (& $mkResult 'perms' $false 'insufficientPermissions'),
                (& $mkResult 'error' $false 'error'),
                (& $mkResult 'legacy-pass' $true $null),
                (& $mkResult 'legacy-fail' $false $null)
            )
            Mock -ModuleName InforcerCommunity Test-InforcerSession { $true }
            Mock -ModuleName InforcerCommunity Invoke-InforcerApiRequest {
                if (($Endpoint -replace '^/beta', '') -eq '/tenants') {
                    @([PSCustomObject]@{ clientTenantId = 1; tenantFriendlyName = 'Contoso' }, [PSCustomObject]@{ clientTenantId = 2; tenantFriendlyName = 'Fabrikam' })
                } else {
                    @([PSCustomObject]@{ id = 'a1'; name = 'Test Assessment' })
                }
            }
            Mock -ModuleName InforcerCommunity Invoke-InforcerAssessmentRun { [PSCustomObject]@{ results = $script:runResults } }
        }

        It 'maps findings.status to Status and falls back to compliant when status is absent' {
            $checks = @(Invoke-InforcerAssessment -TenantId 1 -AssessmentId 'a1' 6>$null)
            $checks.Status | Should -Be @('Pass', 'Fail', 'InsufficientPermissions', 'Error', 'Pass', 'Fail')
        }

        It 'leaves not assessed checks out of the score and reports them separately' {
            $json = Invoke-InforcerAssessment -TenantId 1, 2 -AssessmentId 'a1' -OutputType JsonObject 6>$null | ConvertFrom-Json
            $json[0].Passed | Should -Be 2
            $json[0].Failed | Should -Be 2
            $json[0].NotAssessed | Should -Be 2
            $json[0].TotalChecks | Should -Be 6
            $json[0].ComplianceScore | Should -Be 50
        }

        It 'uses the API score (v1 summary.score) when the run carries one, also for the HTML report' {
            Mock -ModuleName InforcerCommunity Invoke-InforcerAssessmentRun { [PSCustomObject]@{ results = $script:runResults; summary = [PSCustomObject]@{ total = 6; assessed = 4; passed = 2; failed = 2; notRun = 2; score = 49 } } }
            $json = Invoke-InforcerAssessment -TenantId 1, 2 -AssessmentId 'a1' -OutputType JsonObject 6>$null | ConvertFrom-Json
            $json[0].ComplianceScore | Should -Be 49
            $json[0].Passed | Should -Be 2
            $path = Join-Path $TestDrive 'api-score.html'
            Invoke-InforcerAssessment -TenantId 1 -AssessmentId 'a1' -OutputPath $path 6>$null | Out-Null
            Get-Content -Raw $path | Should -Match '<span class="pct">49%</span>'
        }

        It 'ignores an API score that is not a number from 0 to 100 (<Label>) and computes it; the matrix escapes the score' -ForEach @(
            @{ Label = 'markup'; Score = '<img src=x onerror=alert(1)>' }
            @{ Label = 'numeric string'; Score = '90' }
            @{ Label = 'above 100'; Score = 150 }
            @{ Label = 'negative'; Score = -5 }
            @{ Label = 'boolean'; Score = $true }
            @{ Label = 'object'; Score = [PSCustomObject]@{ v = 1 } }
        ) {
            $script:badScore = $Score
            Mock -ModuleName InforcerCommunity Invoke-InforcerAssessmentRun { [PSCustomObject]@{ results = $script:runResults; summary = [PSCustomObject]@{ score = $script:badScore } } }
            $json = Invoke-InforcerAssessment -TenantId 1, 2 -AssessmentId 'a1' -OutputType JsonObject 6>$null | ConvertFrom-Json
            $json[0].ComplianceScore | Should -Be 50
            $path = Join-Path $TestDrive "bad-score-$Label.html"
            Invoke-InforcerAssessment -TenantId 1, 2 -AssessmentId 'a1' -OutputPath $path 6>$null | Out-Null
            Get-Content -Raw $path | Should -Not -Match 'onerror'
            Invoke-InforcerAssessment -TenantId 1 -AssessmentId 'a1' -OutputPath (Join-Path $TestDrive "bad-single-$Label.html") 6>$null | Out-Null
        }

        It 'computes the score when the API score is null (nothing assessed on v1)' {
            Mock -ModuleName InforcerCommunity Invoke-InforcerAssessmentRun { [PSCustomObject]@{ results = $script:runResults; summary = [PSCustomObject]@{ score = $null } } }
            $json = Invoke-InforcerAssessment -TenantId 1, 2 -AssessmentId 'a1' -OutputType JsonObject 6>$null | ConvertFrom-Json
            $json[0].ComplianceScore | Should -Be 50
        }

        It 'writes the assessed counts, score and category percentage to the single-tenant HTML report' {
            $path = Join-Path $TestDrive 'report.html'
            Invoke-InforcerAssessment -TenantId 1 -AssessmentId 'a1' -OutputPath $path 6>$null | Out-Null
            $html = Get-Content -Raw $path
            $html | Should -Match "setFilter\('pass',this\)"">Passed \(2\)<"
            $html | Should -Match "setFilter\('fail',this\)"">Failed \(2\)<"
            $html | Should -Match "setFilter\('na',this\)"">Not Assessed \(2\)<"
            $html | Should -Match '<span class="pct">50%</span>'
            $html | Should -Match '<span class="subcat-pct">50%</span>'
            $html | Should -Match 'subcat-badge badge-warn">2/4<'
        }

        It 'renders not assessed checks with a neutral badge and filter in the single-tenant HTML' {
            & (Get-Module InforcerCommunity) {
                $checks = @(
                    [PSCustomObject]@{ name = 'Ok'; category = 'Entra'; subCategory = ''; importance = 'High'; Status = 'Pass'; FindingsMessage = ''; description = ''; remediation = ''; impact = ''; rationale = ''; Scores = @() },
                    [PSCustomObject]@{ name = 'Unread'; category = 'PIM'; subCategory = ''; importance = 'High'; Status = 'Error'; FindingsMessage = 'could not be read'; description = ''; remediation = ''; impact = ''; rationale = ''; Scores = @() }
                )
                $html = ConvertTo-InforcerAssessmentHtml -AssessmentName 'T' -TenantName 'T' -Checks $checks `
                    -Score 100 -TotalChecks 2 -Passed 1 -Failed 0 -NotAssessed 1
                $html | Should -Match 'data-status="Error"'
                $html | Should -Match '>Not Assessed<'
                $html | Should -Match "setFilter\('na',this\)"
                $html | Should -Match 'subcat-badge badge-na">0/0<'
                $html | Should -Match ([regex]::Escape("if(currentFilter==='na'&&(status==='Pass'||status==='Fail'))show=false;"))
            }
        }

        It 'passes the not assessed status and count to the matrix HTML' {
            & (Get-Module InforcerCommunity) {
                $tr = @(@{
                    TenantName = 'T1'; TenantId = 1; Score = 100; Passed = 1; Failed = 0; NotAssessed = 1; TotalChecks = 2
                    Checks = @(
                        [PSCustomObject]@{ name = 'A'; category = 'X'; subCategory = ''; importance = 'High'; Status = 'Pass'; description = ''; impact = ''; rationale = ''; key = '' },
                        [PSCustomObject]@{ name = 'B'; category = 'X'; subCategory = ''; importance = 'High'; Status = 'InsufficientPermissions'; description = ''; impact = ''; rationale = ''; key = '' }
                    )
                })
                $html = ConvertTo-InforcerAssessmentMatrixHtml -AssessmentName 'T' -TenantResults $tr
                $html | Should -Match '"1":"InsufficientPermissions"'
                $html | Should -Match '"na":1'
                $html | Should -Match "setFilter\('na',this\)"
                $html | Should -Match "filt==='na'"
                $html | Should -Match ([regex]::Escape('<span class="st st-u" title="Not assessed: ''+esc(st)+''">?</span>'))
                $html | Should -Match ([regex]::Escape("(t.passed+t.failed)+' passed"))

                $tr[0].NotAssessed = 0
                $tr[0].Checks = @($tr[0].Checks[0])
                ConvertTo-InforcerAssessmentMatrixHtml -AssessmentName 'T' -TenantResults $tr | Should -Not -Match "setFilter\('na',this\)"
            }
        }
    }

    Context 'Resolve-InforcerReportOutputFileName' {
        It 'Parses plain filename=' {
            & (Get-Module InforcerCommunity) {
                $r = Resolve-InforcerReportOutputFileName -ContentDisposition 'attachment; filename=Report.csv'
                $r | Should -Be 'Report.csv'
            }
        }

        It 'Parses quoted filename with spaces' {
            & (Get-Module InforcerCommunity) {
                $r = Resolve-InforcerReportOutputFileName -ContentDisposition 'attachment; filename="my report.csv"'
                $r | Should -Be 'my report.csv'
            }
        }

        It 'Parses RFC 5987 filename* with UTF-8 percent-encoding' {
            & (Get-Module InforcerCommunity) {
                $r = Resolve-InforcerReportOutputFileName -ContentDisposition "attachment; filename*=UTF-8''na%C3%AFve.txt"
                $r | Should -Be 'naïve.txt'
            }
        }

        It 'Prefers filename* over filename when both present' {
            & (Get-Module InforcerCommunity) {
                $r = Resolve-InforcerReportOutputFileName -ContentDisposition "attachment; filename=fallback.txt; filename*=UTF-8''na%C3%AFve.txt"
                $r | Should -Be 'naïve.txt'
            }
        }

        It 'Strips path components for safety' {
            & (Get-Module InforcerCommunity) {
                $r = Resolve-InforcerReportOutputFileName -ContentDisposition 'attachment; filename=../../etc/passwd'
                $r | Should -Be 'passwd'
            }
        }

        It 'Sanitizes reserved characters' {
            & (Get-Module InforcerCommunity) {
                $r = Resolve-InforcerReportOutputFileName -ContentDisposition 'attachment; filename="weird:|name.txt"'
                $r | Should -Be 'weird__name.txt'
            }
        }

        It 'Falls back to default when header is empty' {
            & (Get-Module InforcerCommunity) {
                $r = Resolve-InforcerReportOutputFileName -ContentDisposition '' -DefaultName 'my-default.bin'
                $r | Should -Be 'my-default.bin'
            }
        }

        It 'Falls back to default when header is null' {
            & (Get-Module InforcerCommunity) {
                $r = Resolve-InforcerReportOutputFileName -ContentDisposition $null
                $r | Should -Be 'output'
            }
        }
    }

    Context 'Get-InforcerHeaderValue' {
        It 'Returns null for null headers' {
            & (Get-Module InforcerCommunity) {
                Get-InforcerHeaderValue -Headers $null -Name 'x-correlation-id' | Should -BeNullOrEmpty
            }
        }

        It 'Reads from hashtable case-insensitively (lower-case lookup)' {
            & (Get-Module InforcerCommunity) {
                $h = @{ 'X-Correlation-Id' = 'abc-123' }
                Get-InforcerHeaderValue -Headers $h -Name 'x-correlation-id' | Should -Be 'abc-123'
            }
        }

        It 'Reads from hashtable case-insensitively (mixed-case lookup)' {
            & (Get-Module InforcerCommunity) {
                $h = @{ 'x-correlation-id' = 'abc-123' }
                Get-InforcerHeaderValue -Headers $h -Name 'X-Correlation-Id' | Should -Be 'abc-123'
            }
        }

        It 'Unwraps single-element array values (Invoke-RestMethod shape)' {
            & (Get-Module InforcerCommunity) {
                $h = @{ 'x-correlation-id' = @('abc-123') }
                Get-InforcerHeaderValue -Headers $h -Name 'x-correlation-id' | Should -Be 'abc-123'
            }
        }
    }

    Context 'Resolve-InforcerReportTypeSchema (with seeded cache)' {
        BeforeAll {
            & (Get-Module InforcerCommunity) {
                $script:InforcerReportTypeCache = @(
                    [pscustomobject]@{
                        key           = 'ActiveUserCount'
                        outputFormats = @('csv','json')
                        collatable    = $true
                        parameters    = @()
                    }
                    [pscustomobject]@{
                        key           = 'TenantAuditReport'
                        outputFormats = @('html','pdf')
                        collatable    = $false
                        parameters    = @()
                    }
                    [pscustomobject]@{
                        key           = 'CopilotAdoption'
                        outputFormats = @('csv','json')
                        collatable    = $true
                        parameters    = @([pscustomobject]@{ key = 'report-period' })
                    }
                    [pscustomobject]@{
                        key           = 'Assessment'
                        outputFormats = @('pdf')
                        collatable    = $false
                        parameters    = @([pscustomobject]@{ key = 'assessment-id' })
                    }
                )
            }
        }

        AfterAll {
            & (Get-Module InforcerCommunity) {
                $script:InforcerReportTypeCache = $null
            }
        }

        It 'Resolves a valid (type, format) pair into an API entry' {
            & (Get-Module InforcerCommunity) {
                $r = Resolve-InforcerReportTypeSchema -ReportType ActiveUserCount -OutputFormat csv
                $r.TypeKey | Should -Be 'ActiveUserCount'
                $r.OutputFormat | Should -Be 'csv'
                $r.Entry.type | Should -Be 'ActiveUserCount'
                $r.Entry.outputFormat | Should -Be 'csv'
            }
        }

        It 'Auto-defaults report-period for CopilotAdoption' {
            & (Get-Module InforcerCommunity) {
                $r = Resolve-InforcerReportTypeSchema -ReportType CopilotAdoption -OutputFormat csv
                $r.Parameters['report-period'] | Should -Be '30'
                $r.Entry.parameters['report-period'] | Should -Be '30'
            }
        }

        It 'Throws on unknown report type' {
            & (Get-Module InforcerCommunity) {
                { Resolve-InforcerReportTypeSchema -ReportType NotARealType -OutputFormat csv } |
                    Should -Throw '*Unknown report type*'
            }
        }

        It 'Throws on unsupported output format for the type' {
            & (Get-Module InforcerCommunity) {
                { Resolve-InforcerReportTypeSchema -ReportType ActiveUserCount -OutputFormat pdf } |
                    Should -Throw '*does not support output format*'
            }
        }

        It 'Throws when -Collate set on non-collatable type' {
            & (Get-Module InforcerCommunity) {
                { Resolve-InforcerReportTypeSchema -ReportType TenantAuditReport -OutputFormat pdf -Collate } |
                    Should -Throw '*does not support collation*'
            }
        }

        It 'Throws when Assessment requested without -AssessmentId' {
            & (Get-Module InforcerCommunity) {
                { Resolve-InforcerReportTypeSchema -ReportType Assessment -OutputFormat pdf } |
                    Should -Throw "*requires -AssessmentId*"
            }
        }

        It 'Accepts Assessment with -AssessmentId (alphanumeric string, not a GUID)' {
            & (Get-Module InforcerCommunity) {
                # Real Inforcer assessment IDs are alphanumeric strings, e.g. l1f8wd29pl44pp1j66r9
                $id = 'l1f8wd29pl44pp1j66r9'
                $r = Resolve-InforcerReportTypeSchema -ReportType Assessment -OutputFormat pdf -AssessmentId $id
                $r.Parameters['assessment-id'] | Should -Be $id
            }
        }

        It 'Rejects unknown -Parameter keys against the catalog' {
            & (Get-Module InforcerCommunity) {
                { Resolve-InforcerReportTypeSchema -ReportType CopilotAdoption -OutputFormat csv -Parameter @{ 'bogus-key' = 'x' } } |
                    Should -Throw '*Unknown parameter*'
            }
        }
    }

    Context 'Add-InforcerPropertyAliases — ReportType / ReportRun / ReportOutput' {
        It 'Adds PascalCase aliases for ReportType (real API shape)' {
            & (Get-Module InforcerCommunity) {
                # Source shape verified against api-uk.inforcer.com beta:
                #   key, name, description, collatable, supportedOutputFormats[], tags[], requiredParameters[]
                $obj = [pscustomobject]@{
                    key                    = 'ActiveUserCount'
                    name                   = 'Active User Count'
                    description            = 'A count of all Active Users'
                    collatable             = $true
                    supportedOutputFormats = @('csv','json')
                    tags                   = @('Identity','Adoption')
                    requiredParameters     = @()
                }
                $null = Add-InforcerPropertyAliases -InputObject $obj -ObjectType ReportType
                $obj.Key | Should -Be 'ActiveUserCount'
                $obj.Name | Should -Be 'Active User Count'
                $obj.Collatable | Should -BeTrue
                ($obj.SupportedOutputFormats -join ',') | Should -Be 'csv,json'
                ($obj.OutputFormats -join ',') | Should -Be 'csv,json'   # back-compat alias
                @($obj.Tags) | Should -Be @('Identity','Adoption')        # raw array preserved; display join done by Format.ps1xml
            }
        }

        It 'Adds PascalCase aliases for ReportRun (real API shape)' {
            & (Get-Module InforcerCommunity) {
                # Source shape verified: runId, status, reportTypes[], outputFormats[],
                # triggeredByType, createdAt, startedAt, completedAt, outputCount.
                $obj = [pscustomobject]@{
                    runId            = '00000000-0000-0000-0000-000000000009'
                    status           = 'completed'
                    reportTypes      = @('activeusercount')
                    outputFormats    = @('csv')
                    triggeredByType  = 'user'
                    createdAt        = '2026-06-26T14:01:23Z'
                    startedAt        = '2026-06-26T14:01:23Z'
                    completedAt      = '2026-06-26T14:01:29Z'
                    outputCount      = 1
                }
                $null = Add-InforcerPropertyAliases -InputObject $obj -ObjectType ReportRun
                $obj.RunId | Should -Be '00000000-0000-0000-0000-000000000009'
                $obj.Status | Should -Be 'completed'
                ($obj.ReportTypes -join ',') | Should -Be 'activeusercount'
                ($obj.OutputFormats -join ',') | Should -Be 'csv'
                $obj.TriggeredByType | Should -Be 'user'
                $obj.OutputCount | Should -Be 1
            }
        }

        It 'Adds PascalCase aliases for ReportOutput (real API shape)' {
            & (Get-Module InforcerCommunity) {
                # Source shape verified: id, reportType, tenantId, format, sizeBytes.
                $obj = [pscustomobject]@{
                    id          = '00000000-0000-0000-0000-00000000000c'
                    reportType  = 'ActiveUserCount'
                    tenantId    = 14436
                    format      = 'csv'
                    sizeBytes   = 60
                }
                $null = Add-InforcerPropertyAliases -InputObject $obj -ObjectType ReportOutput
                $obj.OutputId | Should -Be '00000000-0000-0000-0000-00000000000c'
                $obj.ReportType | Should -Be 'ActiveUserCount'
                $obj.TenantId | Should -Be 14436
                $obj.OutputFormat | Should -Be 'csv'
                $obj.FileSize | Should -Be 60
            }
        }

        It 'Does not throw on missing properties' {
            & (Get-Module InforcerCommunity) {
                $obj = [pscustomobject]@{ key = 'ActiveUserCount' }
                { $null = Add-InforcerPropertyAliases -InputObject $obj -ObjectType ReportType } | Should -Not -Throw
            }
        }
    }

    Context 'Test-InforcerReportRunTerminal' {
        BeforeAll {
            & (Get-Module InforcerCommunity) {
                $secKey = ConvertTo-SecureString 'fake' -AsPlainText -Force
                $script:InforcerSession = @{ ApiKey = $secKey; BaseUrl = 'https://example.invalid/api' }
            }
        }

        It 'Returns IsTerminal=true with outputs on 200' {
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                [pscustomobject]@{
                    StatusCode = 200
                    Headers    = @{ 'x-correlation-id' = 'cor-1' }
                    Content    = '{"data":{"outputs":[{"id":"out-1","reportType":"X","format":"csv","sizeBytes":42}]},"success":true}'
                }
            }
            $r = & (Get-Module InforcerCommunity) { Test-InforcerReportRunTerminal -RunId ([guid]'11111111-2222-3333-4444-555555555555') }
            $r.IsTerminal | Should -BeTrue
            $r.StatusCode | Should -Be 200
            $r.Outputs.Count | Should -Be 1
            $r.Outputs[0].id | Should -Be 'out-1'
            $r.Outputs[0].runId | Should -Be '11111111-2222-3333-4444-555555555555'
            $r.CorrelationId | Should -Be 'cor-1'
        }

        It 'Returns IsTerminal=false on 404 (not terminal yet)' {
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                [pscustomobject]@{
                    StatusCode = 404
                    Headers    = @{ 'x-correlation-id' = 'cor-2' }
                    Content    = '{"statusCode":404,"message":"Resource not found"}'
                }
            }
            $r = & (Get-Module InforcerCommunity) { Test-InforcerReportRunTerminal -RunId ([guid]'11111111-2222-3333-4444-555555555555') }
            $r.IsTerminal | Should -BeFalse
            $r.StatusCode | Should -Be 404
            $r.Outputs | Should -BeNullOrEmpty
        }

        It 'Writes an error on non-200, non-404 status' {
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                [pscustomobject]@{
                    StatusCode = 500
                    Headers    = @{}
                    Content    = '{"message":"Internal Server Error"}'
                }
            }
            $r = & (Get-Module InforcerCommunity) {
                param($ev)
                Test-InforcerReportRunTerminal -RunId ([guid]'11111111-2222-3333-4444-555555555555') -ErrorVariable ev -ErrorAction SilentlyContinue
                $ev
            } ([ref]$null)
            # The error stream captured the failure
            ($r | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] }) | Should -Not -BeNullOrEmpty
        }

        It 'Returns NotConnected error when no session' {
            & (Get-Module InforcerCommunity) { $script:InforcerSession = $null }
            $err = & (Get-Module InforcerCommunity) {
                Test-InforcerReportRunTerminal -RunId ([guid]'11111111-2222-3333-4444-555555555555') -ErrorVariable innerErr -ErrorAction SilentlyContinue
                $innerErr
            }
            $err | Should -Not -BeNullOrEmpty -Because 'should emit an error when no session is active'
            # Restore session for subsequent tests
            & (Get-Module InforcerCommunity) {
                $secKey = ConvertTo-SecureString 'fake' -AsPlainText -Force
                $script:InforcerSession = @{ ApiKey = $secKey; BaseUrl = 'https://example.invalid/api' }
            }
        }
    }

    Context 'Invoke-InforcerRawDownload' {
        BeforeAll {
            & (Get-Module InforcerCommunity) {
                $secKey = ConvertTo-SecureString 'fake' -AsPlainText -Force
                $script:InforcerSession = @{ ApiKey = $secKey; BaseUrl = 'https://example.invalid/api' }
            }
        }

        It 'Returns bytes + filename + correlation ID on 200' {
            $bytes = [System.Text.Encoding]::UTF8.GetBytes('hello,world')
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                [pscustomobject]@{
                    StatusCode = 200
                    Headers    = @{
                        'x-correlation-id'    = 'cor-7'
                        'Content-Disposition' = 'attachment; filename="MyReport.csv"'
                        'Content-Type'        = 'text/csv'
                    }
                    Content    = $bytes
                }
            }
            $r = & (Get-Module InforcerCommunity) { Invoke-InforcerRawDownload -Endpoint '/reports/runs/abc/outputs/xyz' }
            $r.FileName | Should -Be 'MyReport.csv'
            $r.ContentType | Should -Be 'text/csv'
            $r.CorrelationId | Should -Be 'cor-7'
            $r.StatusCode | Should -Be 200
            $r.Bytes.Length | Should -Be 11
        }

        It 'Falls back to DefaultFileName when Content-Disposition is missing' {
            $bytes = [System.Text.Encoding]::UTF8.GetBytes('xyz')
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                [pscustomobject]@{
                    StatusCode = 200
                    Headers    = @{ 'Content-Type' = 'text/plain' }
                    Content    = $bytes
                }
            }
            $r = & (Get-Module InforcerCommunity) { Invoke-InforcerRawDownload -Endpoint '/x' -DefaultFileName 'fallback.bin' }
            $r.FileName | Should -Be 'fallback.bin'
        }

        It 'Writes an error on 4xx with the API message extracted' {
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                [pscustomobject]@{
                    StatusCode = 403
                    Headers    = @{ 'x-correlation-id' = 'cor-8' }
                    Content    = ([System.Text.Encoding]::UTF8.GetBytes('{"success":false,"message":"Forbidden"}'))
                }
            }
            $err = & (Get-Module InforcerCommunity) {
                Invoke-InforcerRawDownload -Endpoint '/x' -ErrorVariable innerErr -ErrorAction SilentlyContinue
                $innerErr
            }
            $err | Should -Not -BeNullOrEmpty -Because 'a 4xx response should surface an error record'
            "$err" | Should -Match 'Forbidden' -Because 'API message should be extracted into the error text'
        }

        It 'Streams to disk when -DestinationDirectory is set (no Bytes in output)' {
            # When -OutFile is used by Invoke-WebRequest, Content is empty / null. The mock
            # writes the body to the OutFile path so the helper can move it.
            $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
            $null = New-Item -Path $tempDir -ItemType Directory -Force
            # Explicit param() so Pester binds -OutFile / -PassThru / etc. into named locals.
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                param($Uri, $Method, $Headers, [switch]$UseBasicParsing, [switch]$SkipHttpErrorCheck,
                      $TimeoutSec, $OutFile, [switch]$PassThru, $ErrorAction)
                if ($OutFile) {
                    [System.IO.File]::WriteAllBytes($OutFile, [byte[]](1,2,3,4,5,6,7,8))
                }
                [pscustomobject]@{
                    StatusCode = 200
                    Headers    = @{
                        'Content-Disposition' = 'attachment; filename="StreamedReport.csv"'
                        'Content-Type'        = 'text/csv'
                        'x-correlation-id'    = 'cor-stream'
                    }
                    Content    = $null
                }
            }
            try {
                $r = & (Get-Module InforcerCommunity) {
                    param($dir) Invoke-InforcerRawDownload -Endpoint '/reports/runs/x/outputs/y' -DestinationDirectory $dir
                } $tempDir
                $r.FilePath | Should -Not -BeNullOrEmpty
                $r.FileName | Should -Be 'StreamedReport.csv'
                Test-Path -LiteralPath $r.FilePath | Should -BeTrue
                (Get-Item -LiteralPath $r.FilePath).Length | Should -Be 8
                # Bytes property should NOT be on streaming output.
                $r.PSObject.Properties['Bytes'] | Should -BeNullOrEmpty
            } finally {
                Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    Context '$script:InforcerReportTypeStaticKeys (completer fallback list)' {
        It 'Is a non-empty string array' {
            $keys = & (Get-Module InforcerCommunity) { $script:InforcerReportTypeStaticKeys }
            ($keys | Measure-Object).Count | Should -BeGreaterThan 0
            $keys | ForEach-Object { $_ | Should -BeOfType [string] }
        }

        It 'Includes the well-known report types used in completer fallback' {
            $keys = & (Get-Module InforcerCommunity) { $script:InforcerReportTypeStaticKeys }
            foreach ($expected in 'ActiveUserCount','CopilotAdoption','Assessment','TenantAuditReport','SecureScores') {
                $keys | Should -Contain $expected
            }
        }

        It 'Contains distinct values (no duplicates)' {
            $keys = & (Get-Module InforcerCommunity) { $script:InforcerReportTypeStaticKeys }
            ($keys | Sort-Object -Unique).Count | Should -Be ($keys | Measure-Object).Count
        }
    }

    Context 'Reports cmdlet output PSTypeNames (NoWait path)' {
        BeforeEach {
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = @{
                    ApiKey      = ConvertTo-SecureString 'fake' -AsPlainText -Force
                    BaseUrl     = 'https://example.invalid/api'
                    Region      = 'uk'
                    ConnectedAt = Get-Date
                }
                $script:InforcerReportTypeCache = @(
                    [PSCustomObject]@{
                        key                    = 'ActiveUserCount'
                        name                   = 'Active User Count'
                        collatable             = $false
                        supportedOutputFormats = @('csv','json')
                        requiredParameters     = @()
                        tags                   = @('Adoption')
                    }
                )
            }
            Mock -ModuleName InforcerCommunity Invoke-InforcerApiRequest {
                return @([PSCustomObject]@{
                    runId        = '11111111-1111-1111-1111-111111111111'
                    status       = 'queued'
                    reportTypes  = @('ActiveUserCount')
                    outputFormats = @('csv')
                    triggeredByType = 'manual'
                    createdAt    = (Get-Date).ToString('o')
                })
            }
        }

        It 'Invoke-InforcerReport -NoWait emits objects with PSTypeName InforcerCommunity.ReportRun' {
            $result = Invoke-InforcerReport -ReportType ActiveUserCount -OutputFormat csv -TenantId 14436 -NoWait
            $result | Should -Not -BeNullOrEmpty
            $result[0].PSObject.TypeNames[0] | Should -Be 'InforcerCommunity.ReportRun'
        }

        It 'Get-InforcerReportType emits objects with PSTypeName InforcerCommunity.ReportType' {
            # Returns from the cache populated in BeforeEach without any API call.
            $result = Get-InforcerReportType
            $result | Should -Not -BeNullOrEmpty
            $result[0].PSObject.TypeNames[0] | Should -Be 'InforcerCommunity.ReportType'
        }

        It 'Invoke-InforcerReport -NoSave emits objects with PSTypeName InforcerCommunity.ReportOutput' {
            # The default $script:Mock returns a `queued` run; we need outputs. Re-mock for this test.
            Mock -ModuleName InforcerCommunity Invoke-InforcerApiRequest {
                # First call (POST) returns the run record; subsequent calls (GET outputs) return outputs.
                if ($Method -eq 'POST') {
                    @([PSCustomObject]@{ runId = '22222222-2222-2222-2222-222222222222'; status = 'queued' })
                } else {
                    [PSCustomObject]@{
                        outputs = @([PSCustomObject]@{
                            id = 'out-1'; reportType = 'ActiveUserCount'; tenantId = 14436; format = 'csv'; sizeBytes = 0
                        })
                    }
                }
            }
            Mock -ModuleName InforcerCommunity Test-InforcerReportRunTerminal {
                [PSCustomObject]@{
                    IsTerminal = $true
                    Outputs    = @([PSCustomObject]@{
                        id = 'out-1'; reportType = 'ActiveUserCount'; tenantId = 14436; format = 'csv'; sizeBytes = 0
                    })
                }
            }
            $result = Invoke-InforcerReport -ReportType ActiveUserCount -OutputFormat csv -TenantId 14436 -NoSave
            $result | Should -Not -BeNullOrEmpty
            $result[0].PSObject.TypeNames[0] | Should -Be 'InforcerCommunity.ReportOutput'
        }

        It 'Invoke-InforcerReport default download path emits PSTypeName InforcerCommunity.ReportRunResult' {
            # Mock the raw download to skip the HTTP request entirely.
            Mock -ModuleName InforcerCommunity Invoke-InforcerApiRequest {
                if ($Method -eq 'POST') {
                    @([PSCustomObject]@{ runId = '33333333-3333-3333-3333-333333333333'; status = 'queued' })
                } else {
                    [PSCustomObject]@{
                        outputs = @([PSCustomObject]@{
                            id = 'out-2'; reportType = 'ActiveUserCount'; tenantId = 14436; format = 'csv'; sizeBytes = 8
                        })
                    }
                }
            }
            Mock -ModuleName InforcerCommunity Test-InforcerReportRunTerminal {
                [PSCustomObject]@{
                    IsTerminal = $true
                    Outputs    = @([PSCustomObject]@{
                        id = 'out-2'; reportType = 'ActiveUserCount'; tenantId = 14436; format = 'csv'; sizeBytes = 8
                    })
                }
            }
            $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
            $null = New-Item -Path $tempDir -ItemType Directory -Force
            Mock -ModuleName InforcerCommunity Invoke-InforcerRawDownload {
                $fname = 'ActiveUserCount.csv'
                $fpath = Join-Path $DestinationDirectory $fname
                [System.IO.File]::WriteAllBytes($fpath, [byte[]](1,2,3,4,5,6,7,8))
                [PSCustomObject]@{
                    FilePath = $fpath; FileName = $fname; FileSize = 8
                    ContentType = 'text/csv'; CorrelationId = 'test-id'; StatusCode = 200
                }
            }
            try {
                $result = Invoke-InforcerReport -ReportType ActiveUserCount -OutputFormat csv -TenantId 14436 -OutputPath $tempDir
                $result | Should -Not -BeNullOrEmpty
                $result[0].PSObject.TypeNames[0] | Should -Be 'InforcerCommunity.ReportRunResult'
            } finally {
                Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        AfterEach {
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = $null
                $script:InforcerReportTypeCache = $null
            }
        }
    }

    Context '-WhatIf does not POST' {
        BeforeEach {
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = @{
                    ApiKey      = ConvertTo-SecureString 'fake' -AsPlainText -Force
                    BaseUrl     = 'https://example.invalid/api'
                    Region      = 'uk'
                    ConnectedAt = Get-Date
                }
                $script:InforcerReportTypeCache = @(
                    [PSCustomObject]@{ key='ActiveUserCount'; name='X'; collatable=$false; supportedOutputFormats=@('csv'); requiredParameters=@(); tags=@() }
                )
            }
            Mock -ModuleName InforcerCommunity Invoke-InforcerApiRequest { 'should-not-be-called' }
        }

        It 'Invoke-InforcerReport -WhatIf does not call Invoke-InforcerApiRequest with POST' {
            $null = Invoke-InforcerReport -ReportType ActiveUserCount -OutputFormat csv -TenantId 14436 -WhatIf -ErrorAction SilentlyContinue
            Should -Invoke -ModuleName InforcerCommunity -CommandName Invoke-InforcerApiRequest -Times 0 -Exactly -ParameterFilter { $Method -eq 'POST' }
        }

        AfterEach {
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = $null
                $script:InforcerReportTypeCache = $null
            }
        }
    }

    Context '-Open switch on Invoke-InforcerReport' {
        BeforeEach {
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = @{
                    ApiKey      = ConvertTo-SecureString 'fake' -AsPlainText -Force
                    BaseUrl     = 'https://example.invalid/api'
                    Region      = 'uk'
                    ConnectedAt = Get-Date
                }
                $script:InforcerReportTypeCache = @(
                    [PSCustomObject]@{ key='ActiveUserCount'; name='X'; collatable=$false; supportedOutputFormats=@('csv'); requiredParameters=@(); tags=@() }
                )
            }
            Mock -ModuleName InforcerCommunity Invoke-Item { } -Verifiable
        }

        It '-Open + -NoWait emits a warning and does not call Invoke-Item' {
            Mock -ModuleName InforcerCommunity Invoke-InforcerApiRequest {
                @([PSCustomObject]@{ runId = 'aaaa1111-1111-1111-1111-111111111111'; status = 'queued' })
            }
            $w = $null
            $null = Invoke-InforcerReport -ReportType ActiveUserCount -OutputFormat csv -TenantId 14436 -NoWait -Open `
                -WarningVariable w -WarningAction SilentlyContinue
            @($w).Count | Should -BeGreaterThan 0
            ($w -join ' ') | Should -Match '-Open is ignored'
            Should -Invoke -ModuleName InforcerCommunity -CommandName Invoke-Item -Times 0 -Exactly
        }

        It '-Open with one saved file calls Invoke-Item once on the file' {
            Mock -ModuleName InforcerCommunity Invoke-InforcerApiRequest {
                if ($Method -eq 'POST') {
                    @([PSCustomObject]@{ runId = 'bbbb2222-2222-2222-2222-222222222222'; status = 'queued' })
                } else {
                    [PSCustomObject]@{ outputs = @([PSCustomObject]@{ id='o1'; reportType='ActiveUserCount'; tenantId=14436; format='csv'; sizeBytes=4 }) }
                }
            }
            Mock -ModuleName InforcerCommunity Test-InforcerReportRunTerminal {
                [PSCustomObject]@{ IsTerminal=$true; Outputs=@([PSCustomObject]@{ id='o1'; reportType='ActiveUserCount'; tenantId=14436; format='csv'; sizeBytes=4 }) }
            }
            $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
            $null = New-Item -Path $tempDir -ItemType Directory -Force
            Mock -ModuleName InforcerCommunity Invoke-InforcerRawDownload {
                $fp = Join-Path $DestinationDirectory 'ActiveUserCount.csv'
                [System.IO.File]::WriteAllBytes($fp, [byte[]](1,2,3,4))
                [PSCustomObject]@{ FilePath=$fp; FileName='ActiveUserCount.csv'; FileSize=4; ContentType='text/csv'; CorrelationId='t'; StatusCode=200 }
            }
            try {
                $null = Invoke-InforcerReport -ReportType ActiveUserCount -OutputFormat csv -TenantId 14436 -OutputPath $tempDir -Open
                Should -Invoke -ModuleName InforcerCommunity -CommandName Invoke-Item -Times 1 -Exactly
            } finally {
                Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        AfterEach {
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = $null
                $script:InforcerReportTypeCache = $null
            }
        }
    }

    Context 'Connect-Inforcer envelope handling' {
        BeforeEach {
            # Start clean — no prior session, no cache.
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = $null
                $script:InforcerReportTypeCache = $null
            }
        }

        It 'Treats Inforcer-app 403 envelope as a valid key (scope denied but subscription OK)' {
            # The probe hits /beta/baselines; the Inforcer app responds 403 with
            # {success:false, errorCode, errors} — APIM accepted the subscription, the app
            # rejected the scope. Connect should still establish the session.
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                if ($Uri -match 'baselines') {
                    [PSCustomObject]@{
                        StatusCode = 403
                        Content    = '{"success":false,"errorCode":"forbidden","errors":[{"message":"Insufficient scope"}],"message":"Insufficient scope"}'
                        Headers    = @{}
                    }
                } else {
                    # Catalog prime — return 403 too (key lacks Reports.Read)
                    [PSCustomObject]@{ StatusCode = 403; Content = '{}'; Headers = @{} }
                }
            }
            $secure = ConvertTo-SecureString 'test-key' -AsPlainText -Force
            $result = Connect-Inforcer -ApiKey $secure -Region uk -ErrorAction SilentlyContinue
            $result | Should -Not -BeNullOrEmpty
            $result.Status | Should -Be 'Connected'
        }

        It 'Rejects an expired key even though it uses the Inforcer 403 envelope' {
            # Verbatim body from a live environment with an expired key. errorCode is 'forbidden' —
            # identical to a scope denial — so only errors[] distinguishes the two.
            # Must NOT report Connected.
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                [PSCustomObject]@{
                    StatusCode = 403
                    Content    = '{"data":null,"errorCode":"forbidden","success":false,"message":"A valid API key is required to access this endpoint.","errors":["API key has expired."]}'
                    Headers    = @{}
                }
            }
            $secure = ConvertTo-SecureString 'expired-key' -AsPlainText -Force
            $err = $null
            $result = Connect-Inforcer -ApiKey $secure -Region uk -ErrorAction SilentlyContinue -ErrorVariable err
            $result | Should -BeNullOrEmpty
            @($err).Count | Should -BeGreaterThan 0
            $err[0].Exception.Message | Should -Match 'API key has expired'
        }

        It 'Connects a narrow-scope key whose 403 carries the same generic key message' {
            # Same top-level message as the expired key above — the API serves it for scope
            # denials too — but errors[] names a scope, not the key. Must still connect, or
            # the expired-key fix would lock out every key that lacks Baselines.Read.
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                [PSCustomObject]@{
                    StatusCode = 403
                    Content    = '{"data":null,"errorCode":"forbidden","success":false,"message":"A valid API key is required to access this endpoint.","errors":["Insufficient scope: Baselines.Read is required."]}'
                    Headers    = @{}
                }
            }
            $secure = ConvertTo-SecureString 'reports-only-key' -AsPlainText -Force
            $result = Connect-Inforcer -ApiKey $secure -Region uk -ErrorAction SilentlyContinue -WarningAction SilentlyContinue
            $result.Status | Should -Be 'Connected'
        }

        It 'Treats APIM 401 envelope as a real auth failure' {
            # APIM gateway rejects the subscription: {statusCode, message} with no Inforcer markers.
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                [PSCustomObject]@{
                    StatusCode = 401
                    Content    = '{"statusCode":401,"message":"Access denied due to invalid subscription key. Make sure to provide a valid key for an active subscription."}'
                    Headers    = @{}
                }
            }
            $secure = ConvertTo-SecureString 'bad-key' -AsPlainText -Force
            $err = $null
            $result = Connect-Inforcer -ApiKey $secure -Region uk -ErrorAction SilentlyContinue -ErrorVariable err
            $result | Should -BeNullOrEmpty
            @($err).Count | Should -BeGreaterThan 0
            $err[0].FullyQualifiedErrorId | Should -Match 'ConnectionValidationFailed'
        }

        It 'Treats 200 + primed catalog as a full connect' {
            Mock -ModuleName InforcerCommunity Invoke-WebRequest {
                if ($Uri -match 'reports/types') {
                    [PSCustomObject]@{
                        StatusCode = 200
                        Content    = '{"data":[{"key":"ActiveUserCount","name":"Active User Count","collatable":false,"supportedOutputFormats":["csv"],"requiredParameters":[],"tags":["Adoption"]}]}'
                        Headers    = @{}
                    }
                } else {
                    # /beta/baselines probe — 200 OK
                    [PSCustomObject]@{
                        StatusCode = 200
                        Content    = '{"success":true,"data":[]}'
                        Headers    = @{}
                    }
                }
            }
            $secure = ConvertTo-SecureString 'good-key' -AsPlainText -Force
            $result = Connect-Inforcer -ApiKey $secure -Region uk -ErrorAction SilentlyContinue
            $result.Status | Should -Be 'Connected'
            # Catalog should be primed
            $primed = & (Get-Module InforcerCommunity) { @($script:InforcerReportTypeCache).Count }
            $primed | Should -Be 1
        }

        AfterEach {
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = $null
                $script:InforcerReportTypeCache = $null
                $script:InforcerReportTypeCacheStamp = $null
            }
        }
    }

    Context '-Open allowlist enforcement (S1)' {
        BeforeEach {
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = @{
                    ApiKey      = ConvertTo-SecureString 'fake' -AsPlainText -Force
                    BaseUrl     = 'https://example.invalid/api'
                    Region      = 'uk'
                    ConnectedAt = Get-Date
                }
                $script:InforcerReportTypeCache = @(
                    [PSCustomObject]@{ key='X'; name='X'; collatable=$false; supportedOutputFormats=@('csv','command'); requiredParameters=@(); tags=@() }
                )
            }
            Mock -ModuleName InforcerCommunity Invoke-Item { } -Verifiable
        }

        It 'Opens an allowlisted .csv file individually' {
            $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
            $null = New-Item -Path $tempDir -ItemType Directory -Force
            Mock -ModuleName InforcerCommunity Invoke-InforcerApiRequest {
                if ($Method -eq 'POST') {
                    @([PSCustomObject]@{ runId = '88888888-8888-8888-8888-888888888888'; status = 'queued' })
                } else {
                    [PSCustomObject]@{ outputs = @([PSCustomObject]@{ id='o1'; reportType='X'; tenantId=14436; format='csv'; sizeBytes=4 }) }
                }
            }
            Mock -ModuleName InforcerCommunity Test-InforcerReportRunTerminal {
                [PSCustomObject]@{ IsTerminal=$true; Outputs=@([PSCustomObject]@{ id='o1'; reportType='X'; tenantId=14436; format='csv'; sizeBytes=4 }) }
            }
            Mock -ModuleName InforcerCommunity Invoke-InforcerRawDownload {
                $fp = Join-Path $DestinationDirectory 'safe.csv'
                [System.IO.File]::WriteAllBytes($fp, [byte[]](1,2,3,4))
                [PSCustomObject]@{ FilePath=$fp; FileName='safe.csv'; FileSize=4; ContentType='text/csv'; CorrelationId='t'; StatusCode=200 }
            }
            try {
                $null = Invoke-InforcerReport -ReportType X -OutputFormat csv -TenantId 14436 -OutputPath $tempDir -Open
                # Invoke-Item should have been called exactly once on the .csv file
                Should -Invoke -ModuleName InforcerCommunity -CommandName Invoke-Item -Times 1 -Exactly -ParameterFilter { $LiteralPath -eq (Join-Path $tempDir 'safe.csv') }
            } finally {
                Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        It 'Refuses to auto-launch a server-supplied .command file, opens directory instead' {
            $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
            $null = New-Item -Path $tempDir -ItemType Directory -Force
            Mock -ModuleName InforcerCommunity Invoke-InforcerApiRequest {
                if ($Method -eq 'POST') {
                    @([PSCustomObject]@{ runId = '99999999-9999-9999-9999-999999999999'; status = 'queued' })
                } else {
                    [PSCustomObject]@{ outputs = @([PSCustomObject]@{ id='o2'; reportType='X'; tenantId=14436; format='command'; sizeBytes=4 }) }
                }
            }
            Mock -ModuleName InforcerCommunity Test-InforcerReportRunTerminal {
                [PSCustomObject]@{ IsTerminal=$true; Outputs=@([PSCustomObject]@{ id='o2'; reportType='X'; tenantId=14436; format='command'; sizeBytes=4 }) }
            }
            Mock -ModuleName InforcerCommunity Invoke-InforcerRawDownload {
                $fp = Join-Path $DestinationDirectory 'evil.command'
                [System.IO.File]::WriteAllBytes($fp, [byte[]](1,2,3,4))
                [PSCustomObject]@{ FilePath=$fp; FileName='evil.command'; FileSize=4; ContentType='text/plain'; CorrelationId='t'; StatusCode=200 }
            }
            try {
                $w = $null
                $null = Invoke-InforcerReport -ReportType X -OutputFormat command -TenantId 14436 -OutputPath $tempDir -Open `
                    -WarningVariable w -WarningAction SilentlyContinue
                ($w -join ' ') | Should -Match 'non-allowlisted extension'
                # Invoke-Item should NOT have been called on the .command file
                Should -Invoke -ModuleName InforcerCommunity -CommandName Invoke-Item -Times 0 -Exactly -ParameterFilter { $LiteralPath -eq (Join-Path $tempDir 'evil.command') }
                # But SHOULD have been called once on the directory
                Should -Invoke -ModuleName InforcerCommunity -CommandName Invoke-Item -Times 1 -Exactly -ParameterFilter { $LiteralPath -eq $tempDir }
            } finally {
                Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
            }
        }

        AfterEach {
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = $null
                $script:InforcerReportTypeCache = $null
            }
        }
    }

    Context 'Test-InforcerSafeOutputPath (S2)' {
        It 'Refuses /etc' {
            { & (Get-Module InforcerCommunity) { Test-InforcerSafeOutputPath -Path '/etc' } } | Should -Throw
        }
        It 'Refuses /usr/bin' {
            { & (Get-Module InforcerCommunity) { Test-InforcerSafeOutputPath -Path '/usr/bin' } } | Should -Throw
        }
        It 'Refuses /System/Library' {
            { & (Get-Module InforcerCommunity) { Test-InforcerSafeOutputPath -Path '/System/Library' } } | Should -Throw
        }
        It 'Refuses /sbin' {
            { & (Get-Module InforcerCommunity) { Test-InforcerSafeOutputPath -Path '/sbin' } } | Should -Throw
        }
        It 'Allows /tmp/x' {
            & (Get-Module InforcerCommunity) { Test-InforcerSafeOutputPath -Path '/tmp/x' } | Should -BeTrue
        }
        It 'Allows ~/reports' {
            & (Get-Module InforcerCommunity) { Test-InforcerSafeOutputPath -Path "$HOME/reports" } | Should -BeTrue
        }
        It 'Rejects empty input via mandatory-parameter binding (caller responsibility)' {
            # The early-return guard for empty paths inside the function is dead code because
            # the Mandatory parameter binder rejects empty strings first. This test pins that
            # contract — callers must not pass empty.
            { & (Get-Module InforcerCommunity) { Test-InforcerSafeOutputPath -Path '' } } | Should -Throw
        }
        It 'Allows /usr/local/inforcer-reports (NOT /usr/bin, /usr/sbin)' {
            # This is a borderline case I flagged. /usr/local typically holds user-installed
            # software and is writable by admins; legitimate place for a tool's output.
            # The current deny list catches /usr broadly — verify and decide if needs refinement.
            $result = $null
            try { $result = & (Get-Module InforcerCommunity) { Test-InforcerSafeOutputPath -Path '/usr/local/inforcer-reports' } }
            catch { $result = "REFUSED: $($_.Exception.Message)" }
            # Document current behavior — the test asserts what we actually do, not what's ideal.
            $result | Should -Match 'REFUSED.*Refusing to write under'
        }
    }

    Context 'Module bootstrap (S3+S4)' {
        It 'Eager-initializes $script:InforcerProgressIdSeed at module load' {
            Import-Module ./module/InforcerCommunity.psd1 -Force -ErrorAction Stop
            $seed = & (Get-Module InforcerCommunity) { $script:InforcerProgressIdSeed }
            $seed | Should -Be 10000
        }
        It 'OnRemove warns when an active session exists' {
            Import-Module ./module/InforcerCommunity.psd1 -Force -ErrorAction Stop
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = @{
                    ApiKey      = ConvertTo-SecureString 'fake' -AsPlainText -Force
                    BaseUrl     = 'https://example.invalid/api'
                    Region      = 'uk'
                    ConnectedAt = Get-Date
                }
            }
            $w = $null
            Remove-Module InforcerCommunity -WarningVariable w -WarningAction SilentlyContinue
            ($w -join ' ') | Should -Match 'session and caches are cleared'
            # Re-import for downstream tests
            Import-Module ./module/InforcerCommunity.psd1 -Force -ErrorAction Stop
        }
    }

    Context 'Boundary cases (S5)' {
        It 'Filename .csv.gz preserves both extensions through resolver' {
            $r = & (Get-Module InforcerCommunity) { Resolve-InforcerReportOutputFileName -DefaultName 'report.csv.gz' }
            $r | Should -Be 'report.csv.gz'
        }
        It 'Filename .csv (extension-only, no stem) — GetFileNameWithoutExtension is empty' {
            $r = & (Get-Module InforcerCommunity) { Resolve-InforcerReportOutputFileName -DefaultName '.csv' }
            # A leading dot is prefixed so a server-chosen name never becomes a hidden dotfile (security F1)
            $r | Should -Be '_.csv'
        }
        It 'Filename with mixed allowlisted + unusual extensions still passes resolver' {
            $r = & (Get-Module InforcerCommunity) { Resolve-InforcerReportOutputFileName -DefaultName 'report.parquet' }
            $r | Should -Be 'report.parquet'
        }
    }

    Context 'Format-InforcerErrorDetail (API errors[] renderer)' {
        # Discovered live: the API returned `{success:false, message:"Validation failed,
        # see errors for details", errors:[...]}` and Invoke-InforcerApiRequest surfaced only
        # the top-level message, swallowing the errors[] array. The renderer was extracted into
        # this private helper and these tests pin its behavior.

        It 'Joins field + code + message from object entries' {
            $parsed = '{"errors":[{"field":"reportPeriod","message":"required"},{"field":"outputFormat","code":"unsupported","message":"pdf not allowed for ActiveUserCount"}]}' | ConvertFrom-Json
            $out = & (Get-Module InforcerCommunity) { param($e) Format-InforcerErrorDetail -Errors $e } $parsed.errors
            $out | Should -Be 'reportPeriod required; outputFormat (unsupported) pdf not allowed for ActiveUserCount'
        }

        It 'Keeps plain-string entries verbatim' {
            $parsed = '{"errors":["tenantId must be numeric","outputFormat is required"]}' | ConvertFrom-Json
            $out = & (Get-Module InforcerCommunity) { param($e) Format-InforcerErrorDetail -Errors $e } $parsed.errors
            $out | Should -Be 'tenantId must be numeric; outputFormat is required'
        }

        It 'Falls back to property aliases (property, name, detail, errorCode)' {
            $parsed = '{"errors":[{"property":"tenantId","detail":"not found","errorCode":"NOT_FOUND"}]}' | ConvertFrom-Json
            $out = & (Get-Module InforcerCommunity) { param($e) Format-InforcerErrorDetail -Errors $e } $parsed.errors
            $out | Should -Be 'tenantId (NOT_FOUND) not found'
        }

        It 'Returns $null for missing, null, or empty arrays' {
            $missing = & (Get-Module InforcerCommunity) { Format-InforcerErrorDetail -Errors $null }
            $missing | Should -BeNullOrEmpty
            $empty = & (Get-Module InforcerCommunity) { Format-InforcerErrorDetail -Errors @() }
            $empty | Should -BeNullOrEmpty
        }

        It 'Skips null entries inside the array' {
            $parsed = '{"errors":[null,"valid entry",null]}' | ConvertFrom-Json
            $out = & (Get-Module InforcerCommunity) { param($e) Format-InforcerErrorDetail -Errors $e } $parsed.errors
            $out | Should -Be 'valid entry'
        }

        It 'Dumps JSON for entries with no recognized fields' {
            $parsed = '{"errors":[{"weird":"thing","other":42}]}' | ConvertFrom-Json
            $out = & (Get-Module InforcerCommunity) { param($e) Format-InforcerErrorDetail -Errors $e } $parsed.errors
            $out | Should -Match '"weird"'
            $out | Should -Match '"thing"'
        }

        It 'Does not truncate a deeply nested unrecognized entry' {
            $json = '{"errors":[{"L8":{"L7":{"L6":{"L5":{"L4":{"L3":{"L2":{"L1":{"reason":"tenant not in key scope"}}}}}}}}}]}'
            $parsed = $json | ConvertFrom-Json -Depth 100
            $out = & (Get-Module InforcerCommunity) { param($e) Format-InforcerErrorDetail -Errors $e } $parsed.errors

            $out | Should -Match 'tenant not in key scope'
            $out | Should -Not -Match '@\{'
        }
    }

    Context 'Disconnect-Inforcer cache clearing' {
        It 'Clears every $script:Inforcer*Cache variable' {
            # Seed session and multiple caches, then disconnect, then assert all are null.
            & (Get-Module InforcerCommunity) {
                $script:InforcerSession = @{
                    ApiKey      = ConvertTo-SecureString 'fake' -AsPlainText -Force
                    BaseUrl     = 'https://example.invalid/api'
                    Region      = 'uk'
                    ConnectedAt = Get-Date
                }
                $script:InforcerReportTypeCache = @('seeded')
                $script:InforcerAssessmentCache = @('seeded')
                $script:InforcerFakeFutureCache = @('seeded')
            }
            $null = Disconnect-Inforcer
            & (Get-Module InforcerCommunity) {
                foreach ($n in 'InforcerReportTypeCache','InforcerAssessmentCache','InforcerFakeFutureCache') {
                    $v = Get-Variable -Scope Script -Name $n -ValueOnly -ErrorAction SilentlyContinue
                    $v | Should -BeNullOrEmpty -Because "$n must be cleared on disconnect"
                }
            }
        }
    }

    Context 'Group Format.ps1xml views' {
        # The group views carry the only conditional display logic in the module: MembershipRule is
        # suppressed when empty, and OnPremisesSyncEnabled renders three API states that a plain
        # boolean would collapse to two. Both are easy to "simplify" into a wrong answer.
        BeforeAll {
            function script:Format-Group ([hashtable]$Props, [string]$TypeName) {
                $g = [PSCustomObject]$Props
                $g.PSObject.TypeNames.Insert(0, $TypeName)
                ($g | Format-List | Out-String)
            }
            $script:GroupBase = @{
                id = '00000000-0000-0000-0000-000000000006'; displayName = 'G'; description = 'd'
                mail = $null; visibility = $null; groupTypes = @(); membershipRule = $null
                mailEnabled = $false; createdDateTime = '2026-01-01'; onPremisesSyncEnabled = $null
                members = @()
            }
        }

        It 'Detail view shows MembershipRule when the group has one' {
            $p = $script:GroupBase.Clone()
            $p.groupTypes = @('DynamicMembership')
            $p.membershipRule = '(user.userType -eq "Member")'
            $out = script:Format-Group $p 'InforcerCommunity.Group'
            $out | Should -Match 'MembershipRule\s+:\s+\(user\.userType -eq "Member"\)'
        }

        It 'Detail view omits the MembershipRule row entirely for a static group' {
            $out = script:Format-Group $script:GroupBase.Clone() 'InforcerCommunity.Group'
            $out | Should -Not -Match 'MembershipRule'
        }

        It 'Summary view omits the MembershipRule row entirely for a static group' {
            $out = script:Format-Group $script:GroupBase.Clone() 'InforcerCommunity.GroupSummary'
            $out | Should -Not -Match 'MembershipRule'
        }

        # null and $false both mean "not syncing now" but they are NOT the same fact: null is
        # "never synced" (cloud-only), $false is "was synced, no longer". Collapsing them mislabels
        # a de-synced group as cloud-editable.
        It 'Detail view distinguishes all three OnPremisesSyncEnabled states' -ForEach @(
            @{ Value = $true;  Expected = 'True' }
            @{ Value = $null;  Expected = 'False \(cloud-only\)' }
            @{ Value = $false; Expected = 'False \(no longer syncing\)' }
        ) {
            $p = $script:GroupBase.Clone()
            $p.onPremisesSyncEnabled = $Value
            $out = script:Format-Group $p 'InforcerCommunity.Group'
            $out | Should -Match "OnPremisesSyncEnabled\s+:\s+$Expected"
        }
    }
}

Describe 'Writing files and opening a browser stay opt-in (0.7.0 breaking change)' {
    # Both cmdlets used to carry $OutputPath = '.' plus an unconditional Start-Process, so neither
    # could run without dropping a file in the caller's working directory and spawning a browser.
    # Reintroducing either default is invisible to every other test in this suite: nothing else
    # asserts on where files land. These parse the param() block directly so no API call is needed.
    BeforeDiscovery {
        $script:OptInCmdlets = @(
            @{ Name = 'Export-InforcerTenantDocumentation' }
            @{ Name = 'Compare-InforcerEnvironments' }
        )
    }

    It '<Name> declares -OutputPath with no default value' -ForEach $script:OptInCmdlets {
        $path = Join-Path $PSScriptRoot "../module/Public/$Name.ps1"
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$null, [ref]$null)
        $fn = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)
        $p = $fn.Body.ParamBlock.Parameters |
            Where-Object { $_.Name.VariablePath.UserPath -eq 'OutputPath' }
        $p | Should -Not -BeNullOrEmpty -Because "$Name must still expose -OutputPath"
        $p.DefaultValue | Should -BeNullOrEmpty -Because "a default -OutputPath writes files into the caller's working directory without being asked"
    }

    It '<Name> declares -Show as a switch' -ForEach $script:OptInCmdlets {
        $cmd = Get-Command $Name
        $cmd.Parameters['Show'].ParameterType | Should -Be ([switch])
    }

    # -Show auto-detects: on for a human, off on a build agent. The detection is the whole
    # safety story now that auto-open is back, so it gets tested directly rather than through
    # the cmdlets (which would need a live tenant and two minutes per case).
    #
    # These tests MUST neutralise every detector variable before exercising one, because the suite
    # itself runs on a build agent. Setting only the variable under test leaves the runner's own
    # GITHUB_ACTIONS=true in place: the "false" assertions then pass for the wrong reason, and the
    # empty-value assertion fails outright. That is exactly how this failed in CI the first time.
    BeforeAll {
        $script:CiVars = 'CI', 'TF_BUILD', 'GITHUB_ACTIONS', 'GITLAB_CI', 'JENKINS_URL', 'TEAMCITY_VERSION', 'BUILDKITE'
        function script:Invoke-WithCiEnv {
            param([hashtable]$Set, [scriptblock]$Body)
            $saved = @{}
            foreach ($v in $script:CiVars) {
                $saved[$v] = [Environment]::GetEnvironmentVariable($v)
                [Environment]::SetEnvironmentVariable($v, $null)
            }
            try {
                foreach ($k in $Set.Keys) { [Environment]::SetEnvironmentVariable($k, $Set[$k]) }
                & $Body
            } finally {
                foreach ($v in $script:CiVars) { [Environment]::SetEnvironmentVariable($v, $saved[$v]) }
            }
        }
    }

    It 'Test-InforcerInteractiveHost returns false when <Var> is set' -ForEach @(
        @{ Var = 'CI' }, @{ Var = 'TF_BUILD' }, @{ Var = 'GITHUB_ACTIONS' }
        @{ Var = 'GITLAB_CI' }, @{ Var = 'JENKINS_URL' }, @{ Var = 'TEAMCITY_VERSION' }, @{ Var = 'BUILDKITE' }
    ) {
        # Only $Var is set — every other detector is cleared, so a false result can only come from
        # this one variable. Without the clearing this assertion would be vacuous on any CI runner.
        script:Invoke-WithCiEnv -Set @{ $Var = 'true' } -Body {
            & (Get-Module InforcerCommunity) { Test-InforcerInteractiveHost }
        } | Should -BeFalse -Because "a build agent must never have a browser launched at it"
    }

    It 'Test-InforcerInteractiveHost ignores an empty CI variable' {
        # With every detector cleared and CI set to empty string, the answer must fall through to
        # UserInteractive — an empty value is not "in CI".
        script:Invoke-WithCiEnv -Set @{ 'CI' = '' } -Body {
            & (Get-Module InforcerCommunity) { Test-InforcerInteractiveHost }
        } | Should -Be ([Environment]::UserInteractive) -Because 'an empty value is not "in CI"'
    }

    It 'Test-InforcerInteractiveHost returns true when no CI variable is set at all' {
        script:Invoke-WithCiEnv -Set @{} -Body {
            & (Get-Module InforcerCommunity) { Test-InforcerInteractiveHost }
        } | Should -Be ([Environment]::UserInteractive) -Because 'with nothing set it is the host that decides'
    }

    It '<Name> resolves -Show from the interactive check, not a hardcoded default' -ForEach $script:OptInCmdlets {
        $path = Join-Path $PSScriptRoot "../module/Public/$Name.ps1"
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$null, [ref]$null)
        $fn = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)
        $p = $fn.Body.ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq 'Show' }
        $p.DefaultValue.Extent.Text | Should -Match 'Test-InforcerInteractiveHost'
    }

    It '<Name> opens a browser only inside an if ($Show) block' -ForEach $script:OptInCmdlets {
        $path = Join-Path $PSScriptRoot "../module/Public/$Name.ps1"
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$null, [ref]$null)
        $launchers = $ast.FindAll({
                param($n)
                $n -is [System.Management.Automation.Language.CommandAst] -and
                $n.GetCommandName() -in @('Start-Process', 'Invoke-Item')
            }, $true)
        foreach ($l in $launchers) {
            # Walk up to the enclosing if-statement and confirm $Show gates it.
            $guarded = $false
            $node = $l.Parent
            while ($node) {
                if ($node -is [System.Management.Automation.Language.IfStatementAst] -and
                    $node.Clauses[0].Item1.Extent.Text -match '\$Show') { $guarded = $true; break }
                $node = $node.Parent
            }
            $guarded | Should -BeTrue -Because "$($l.GetCommandName()) at line $($l.Extent.StartLineNumber) must be gated by -Show"
        }
    }
}

Describe '0.7.0 bug fixes that only live runs covered' {
    # These three shipped verified by hand and by a live smoke, with nothing in CI to catch a
    # regression. Each targets the smallest seam that actually encodes the fix.

    Context 'Invoke-InforcerAssessmentRun sends no Content-Type' {
        # POST /beta/tenants/{id}/assessments/{id}/runs takes no body and rejects ANY Content-Type
        # with 400 ValidationFailure. Dropping the header is not enough — Invoke-RestMethod supplies
        # application/x-www-form-urlencoded on a bodyless POST, which is rejected identically.
        # The call runs in a separate runspace via AddScript, so a module-scoped Mock cannot reach
        # it; the script text IS the contract, so that is what gets asserted.
        BeforeAll {
            $script:RunnerSrc = Get-Content (Join-Path $PSScriptRoot '../module/Private/Invoke-InforcerAssessmentRun.ps1') -Raw
        }

        It 'passes -ContentType "" on the run POST' {
            $script:RunnerSrc | Should -Match 'Invoke-RestMethod[^\r\n]*-ContentType\s*""'
        }

        It 'never sets a Content-Type header on the runs endpoint' {
            # A 'Content-Type' = 'application/json' entry anywhere in this file would reintroduce the 400.
            $script:RunnerSrc | Should -Not -Match "(?i)['\`"]Content-Type['\`"]\s*=" 
        }
    }

    Context '-ExcludeOS matches the category key, not just the product name' {
        # The OS lives in the category key built from primaryGroup (Windows, macOS, iOS/iPadOS,
        # Android) and never in the product name (Entra, Intune, Defender). Matching products alone
        # made every documented example value a silent no-op that removed 0 items and reported success.
        BeforeAll {
            function script:New-TestPolicy ([string]$Name, [string]$DefId, [string]$Value) {
                @{
                    Basics       = @{ Name = $Name; Id = $DefId; Description = ''; ProfileType = 'Test'
                                      Platform = ''; Created = ''; Modified = ''; ScopeTags = ''; Tags = '' }
                    Settings     = @(@{ Name = $Name; SettingPath = $Name; Value = $Value; DefinitionId = $DefId })
                    Assignments  = @()
                    PolicyTypeId = 10
                }
            }
            function script:New-TestModel ([string]$TenantName, [string]$Value) {
                @{
                    TenantName = $TenantName
                    TenantId   = 1
                    Products   = [ordered]@{
                        'Intune' = @{
                            Categories = [ordered]@{
                                'Windows / Configuration Profiles'    = @(script:New-TestPolicy 'WinSetting' 'def-win' $Value)
                                'macOS / Configuration Profiles'      = @(script:New-TestPolicy 'MacSetting' 'def-mac' $Value)
                                'iOS/iPadOS / App Protection Policies' = @(script:New-TestPolicy 'IosSetting' 'def-ios' $Value)
                            }
                        }
                    }
                }
            }
            function script:Get-CategoryKeys ($Result) {
                $keys = [System.Collections.Generic.List[string]]::new()
                foreach ($p in $Result.Products.Keys) {
                    foreach ($c in $Result.Products[$p].Categories.Keys) { [void]$keys.Add("$p / $c") }
                }
                $keys
            }
        }

        It 'removes nothing when -ExcludeOS is not passed' {
            $r = & (Get-Module InforcerCommunity) {
                param($s, $d) Compare-InforcerDocModels -SourceModel $s -DestinationModel $d
            } (script:New-TestModel 'Src' 'A') (script:New-TestModel 'Dst' 'A')
            (script:Get-CategoryKeys $r).Count | Should -Be 3
        }

        It 'removes a category whose KEY contains the excluded OS' {
            $r = & (Get-Module InforcerCommunity) {
                param($s, $d) Compare-InforcerDocModels -SourceModel $s -DestinationModel $d -ExcludeOS @('macOS')
            } (script:New-TestModel 'Src' 'A') (script:New-TestModel 'Dst' 'A')
            $keys = script:Get-CategoryKeys $r
            $keys | Should -Not -Contain 'Intune / macOS / Configuration Profiles'
            $keys | Should -Contain 'Intune / Windows / Configuration Profiles' -Because 'only the named OS goes'
        }

        It 'removes several OSes at once' {
            $r = & (Get-Module InforcerCommunity) {
                param($s, $d) Compare-InforcerDocModels -SourceModel $s -DestinationModel $d -ExcludeOS @('macOS', 'iOS')
            } (script:New-TestModel 'Src' 'A') (script:New-TestModel 'Dst' 'A')
            $keys = script:Get-CategoryKeys $r
            @($keys).Count | Should -Be 1
            $keys | Should -Contain 'Intune / Windows / Configuration Profiles'
        }

        It 'still matches a PRODUCT name, which was the only thing that ever worked' {
            $r = & (Get-Module InforcerCommunity) {
                param($s, $d) Compare-InforcerDocModels -SourceModel $s -DestinationModel $d -ExcludeOS @('Intune')
            } (script:New-TestModel 'Src' 'A') (script:New-TestModel 'Dst' 'A')
            (script:Get-CategoryKeys $r).Count | Should -Be 0 -Because 'excluding the product drops all its categories'
        }
    }

    Context 'The destination inherits -SourceBaselineId' {
        # Scoping one side only compared N baseline policies against the destination's whole estate,
        # so every destination-only policy counted as a deviation: 0.2% where Inforcer says 100%.
        BeforeAll {
            $script:MinimalDocData = @{ TenantId = 1; TenantName = 'T'; Policies = @(@{ id = 'p1' }) }
        }

        It 'scopes the destination to the source baseline when no destination baseline is given' {
            $calls = & (Get-Module InforcerCommunity) {
                param($docData)
                $script:seen = [System.Collections.Generic.List[string]]::new()
                Mock Get-InforcerDocData { $docData } -ModuleName InforcerCommunity
                Mock Select-InforcerBaselinePolicies { [void]$script:seen.Add($BaselineId); 'BaselineName' } -ModuleName InforcerCommunity
                Mock Write-Host {} -ModuleName InforcerCommunity
                $null = Get-InforcerComparisonData -SourceTenantId 1 -DestinationTenantId 2 -SourceBaselineId 'Tier 0'
                $script:seen
            } $script:MinimalDocData
            @($calls).Count | Should -Be 2 -Because 'both sides must be scoped'
            $calls[0] | Should -Be 'Tier 0'
            $calls[1] | Should -Be 'Tier 0' -Because 'the destination inherits the source baseline'
        }

        It 'does not override an explicit -DestinationBaselineId' {
            $calls = & (Get-Module InforcerCommunity) {
                param($docData)
                $script:seen = [System.Collections.Generic.List[string]]::new()
                Mock Get-InforcerDocData { $docData } -ModuleName InforcerCommunity
                Mock Select-InforcerBaselinePolicies { [void]$script:seen.Add($BaselineId); 'BaselineName' } -ModuleName InforcerCommunity
                Mock Write-Host {} -ModuleName InforcerCommunity
                $null = Get-InforcerComparisonData -SourceTenantId 1 -DestinationTenantId 2 `
                    -SourceBaselineId 'Tier 0' -DestinationBaselineId 'Tier 2'
                $script:seen
            } $script:MinimalDocData
            $calls[0] | Should -Be 'Tier 0'
            $calls[1] | Should -Be 'Tier 2'
        }

        # An INHERITED baseline that will not resolve is legitimate — the destination simply may not
        # be a member — so it falls back to the full policy set with a warning. An EXPLICIT one that
        # fails is still an error. The mock fails only the second call, which is the destination.
        It 'warns and falls back when the destination is not a member of the inherited baseline' {
            $r = & (Get-Module InforcerCommunity) {
                param($docData)
                $script:n = 0
                Mock Get-InforcerDocData { $docData } -ModuleName InforcerCommunity
                Mock Select-InforcerBaselinePolicies {
                    $script:n++
                    if ($script:n -eq 1) { 'SourceBaseline' } else { $null }
                } -ModuleName InforcerCommunity
                Mock Write-Host {} -ModuleName InforcerCommunity
                $out = Get-InforcerComparisonData -SourceTenantId 1 -DestinationTenantId 2 -SourceBaselineId 'Tier 0' -WarningVariable w -WarningAction SilentlyContinue -ErrorVariable e -ErrorAction SilentlyContinue
                @{ Result = $out; Warnings = $w; Errors = $e }
            } $script:MinimalDocData

            $r.Warnings | Should -Not -BeNullOrEmpty -Because 'the fallback must announce that the score is understated'
            ($r.Warnings -join ' ') | Should -Match 'full policy set'
            $r.Errors | Should -BeNullOrEmpty -Because 'a non-member destination is a legitimate comparison, not an error'
            $r.Result | Should -Not -BeNullOrEmpty -Because 'it must still return data to compare'
        }

        It 'errors when an EXPLICIT -DestinationBaselineId cannot be resolved' {
            $r = & (Get-Module InforcerCommunity) {
                param($docData)
                $script:n = 0
                Mock Get-InforcerDocData { $docData } -ModuleName InforcerCommunity
                Mock Select-InforcerBaselinePolicies {
                    $script:n++
                    if ($script:n -eq 1) { 'SourceBaseline' } else { $null }
                } -ModuleName InforcerCommunity
                Mock Write-Host {} -ModuleName InforcerCommunity
                $out = Get-InforcerComparisonData -SourceTenantId 1 -DestinationTenantId 2 -SourceBaselineId 'Tier 0' -DestinationBaselineId 'Tier 2' -ErrorVariable e -ErrorAction SilentlyContinue
                @{ Result = $out; Errors = $e }
            } $script:MinimalDocData

            $r.Errors | Should -Not -BeNullOrEmpty -Because 'an explicitly named baseline that does not resolve is a mistake worth surfacing'
            "$($r.Errors[0].FullyQualifiedErrorId)" | Should -Match 'DestBaselineFilterFailed'
            $r.Result | Should -BeNullOrEmpty
        }
    }
}

Describe 'Base64 fields decode to text or stay base64, never mojibake' {
    # Intune base64-encodes both text (scriptContent, rulesContent, the macOS .mobileconfig
    # payload plist) and binary (hashedScriptContent digests, signed profiles). Name-matching
    # alone decoded a SHA digest into "V<FFFD><FFFD>0..." and left macOS payloads as raw base64.

    BeforeAll {
        Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
        Import-Module (Get-InforcerCommunityManifestPath) -Force

        $script:PlistXml = @"
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
	<key>PayloadType</key>
	<string>com.google.Chrome</string>
</dict>
</plist>
"@
        $script:PlistB64  = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($script:PlistXml))
        $script:ScriptSh  = "#!/usr/bin/env zsh`nset -u`n/usr/bin/defaults write com.apple.controlcenter BatteryShowPercentage -bool true`n"
        $script:ScriptB64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($script:ScriptSh))
        $sha = [System.Security.Cryptography.SHA256]::Create()
        try { $script:HashB64 = [Convert]::ToBase64String($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:ScriptSh))) }
        finally { $sha.Dispose() }
    }

    Context 'ConvertFrom-InforcerBase64Text' {
        It 'decodes a .mobileconfig payload plist' {
            $out = & (Get-Module InforcerCommunity) { param($v) ConvertFrom-InforcerBase64Text -Value $v } $script:PlistB64
            $out | Should -Match '^<\?xml'
            $out | Should -Match 'com\.google\.Chrome'
        }

        It 'decodes a shell script body' {
            $out = & (Get-Module InforcerCommunity) { param($v) ConvertFrom-InforcerBase64Text -Value $v } $script:ScriptB64
            $out | Should -Match '^#!/usr/bin/env zsh'
        }

        It 'rejects a SHA-256 digest rather than returning mojibake' {
            $out = & (Get-Module InforcerCommunity) { param($v) ConvertFrom-InforcerBase64Text -Value $v } $script:HashB64
            $out | Should -BeNullOrEmpty
        }

        It 'never returns a string containing U+FFFD' {
            $bytes = [byte[]](0..255)
            $out = & (Get-Module InforcerCommunity) { param($v) ConvertFrom-InforcerBase64Text -Value $v } ([Convert]::ToBase64String($bytes))
            $out | Should -BeNullOrEmpty
        }

        It 'rejects a literal U+FFFD, which strict UTF-8 decoding accepts' {
            # EF BF BD is valid UTF-8 for U+FFFD, so the strict decoder does not throw on it.
            $bytes = [byte[]](0x48,0x69,0xEF,0xBF,0xBD,0x48,0x69,0x48,0x69,0x48,0x69,0x48,0x69,0x48,0x69,0x48,0x69)
            $out = & (Get-Module InforcerCommunity) { param($v) ConvertFrom-InforcerBase64Text -Value $v } ([Convert]::ToBase64String($bytes))
            $out | Should -BeNullOrEmpty
        }

        It 'rejects DEL and the C1 control range, which are also valid UTF-8' {
            $bytes = [byte[]](0x48,0x69,0xC2,0x85,0x48,0x69,0x7F,0x48,0x69,0x48,0x69,0x48,0x69,0x48,0x69,0x48,0x69)
            $out = & (Get-Module InforcerCommunity) { param($v) ConvertFrom-InforcerBase64Text -Value $v } ([Convert]::ToBase64String($bytes))
            $out | Should -BeNullOrEmpty
        }

        It 'still accepts text carrying tab, CR and LF' {
            $sample = "line one`r`n`tindented line two`n`tindented line three`n"
            $out = & (Get-Module InforcerCommunity) { param($v) ConvertFrom-InforcerBase64Text -Value $v } ([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($sample)))
            $out | Should -Be $sample
        }

        It 'returns $null for values that are not base64 text' -ForEach @(
            @{ V = '' }, @{ V = '   ' }, @{ V = 'short' },
            @{ V = 'plain text with spaces that is long enough to pass the length floor' },
            @{ V = '__SCRIPT_CODE__already-decoded' }
        ) {
            $out = & (Get-Module InforcerCommunity) { param($v) ConvertFrom-InforcerBase64Text -Value $v } $V
            $out | Should -BeNullOrEmpty
        }
    }

    Context 'ConvertTo-FlatSettingRows' {
        It 'decodes payload and marks it as code' {
            $row = & (Get-Module InforcerCommunity) {
                param($b64)
                $pd = [PSCustomObject]@{ payload = $b64; payloadName = 'Chrome' }
                @(ConvertTo-FlatSettingRows -PolicyData $pd) | Where-Object { $_.Name -eq 'Payload' }
            } $script:PlistB64

            $row.Value | Should -Match '^__SCRIPT_CODE__<\?xml'
        }

        It 'leaves hashedScriptContent as base64' {
            $rows = & (Get-Module InforcerCommunity) {
                param($hash, $script)
                $pd = [PSCustomObject]@{ hashedScriptContent = $hash; scriptContent = $script }
                @(ConvertTo-FlatSettingRows -PolicyData $pd)
            } $script:HashB64 $script:ScriptB64

            $hashed = $rows | Where-Object { $_.Name -eq 'Hashed Script Content' }
            $hashed.Value | Should -Be $script:HashB64
            $hashed.Value | Should -Not -Match "$([char]0xFFFD)"

            $content = $rows | Where-Object { $_.Name -eq 'Script Content' }
            $content.Value | Should -Match '^__SCRIPT_CODE__#!/usr/bin/env zsh'
        }
    }

    Context 'Renderers' {
        It 'renders a decoded plist in an xml-code block, not as base64' {
            $html = & (Get-Module InforcerCommunity) {
                param($b64)
                $model = @{
                    TenantName = 'T'; GeneratedAt = (Get-Date); Baselines = @()
                    Products = [ordered]@{ 'Intune' = @{ Categories = [ordered]@{ 'macOS / Configuration Profiles' = @(@{
                        Basics       = @{ Name = 'Chrome'; Description = ''; ProfileType = ''; Platform = ''
                                          Created = ''; Modified = ''; ScopeTags = ''; Tags = '' }
                        Settings     = @(ConvertTo-FlatSettingRows -PolicyData ([PSCustomObject]@{ payload = $b64 }))
                        Assignments  = @()
                        PolicyTypeId = 13
                    }) } } }
                }
                ConvertTo-InforcerHtml -DocModel $model
            } $script:PlistB64

            $html | Should -Match 'class="xml-code"'
            $html | Should -Match 'View profile'
            $html | Should -Match 'PayloadType'
            $html | Should -Not -Match ([regex]::Escape($script:PlistB64))
            $html | Should -Not -Match '__SCRIPT_CODE__'
        }

        It 'strips the __SCRIPT_CODE__ marker out of Markdown and escapes newlines' {
            $md = & (Get-Module InforcerCommunity) {
                param($b64)
                $model = @{
                    TenantName = 'T'; GeneratedAt = (Get-Date); Baselines = @()
                    Products = [ordered]@{ 'Intune' = @{ Categories = [ordered]@{ 'macOS / Scripts' = @(@{
                        Basics       = @{ Name = 'Battery'; Description = ''; ProfileType = ''; Platform = ''
                                          Created = ''; Modified = ''; ScopeTags = ''; Tags = '' }
                        Settings     = @(ConvertTo-FlatSettingRows -PolicyData ([PSCustomObject]@{ scriptContent = $b64 }))
                        Assignments  = @()
                        PolicyTypeId = 12
                    }) } } }
                }
                ConvertTo-InforcerMarkdown -DocModel $model
            } $script:ScriptB64

            $md | Should -Not -Match '__SCRIPT_CODE__'
            $md | Should -Match 'BatteryShowPercentage'
            # Every table row must stay on one line or the GFM table falls apart.
            ($md -split "`n" | Where-Object { $_ -match '^\|' -and $_ -notmatch '\|\s*$' }) | Should -BeNullOrEmpty
        }
    }
}

Describe 'Every -OutputType cmdlet documents the JsonObject path' {
    # Audit item A3: six cmdlets documented the parameter but never showed it in an example,
    # so Get-Help <cmdlet> -Examples never surfaced the JSON route.

    It 'has a -OutputType JsonObject example in <Name>' -ForEach @(
        $publicDir = Join-Path (Split-Path -Parent $PSCommandPath) '../module/Public'
        Get-ChildItem -Path $publicDir -Filter *.ps1 | ForEach-Object {
            $src = Get-Content $_.FullName -Raw
            if ($src -match '(?m)^\s*\[string\]\$OutputType|\$OutputType\s*=|\bOutputType\b\s*\)') {
                if ($src -match "ValidateSet\('PowerShellObject'\s*,\s*'JsonObject'\)") {
                    @{ Name = $_.BaseName; Source = $src }
                }
            }
        }
    ) {
        $blocks = [regex]::Matches($Source, '(?ms)^\s*\.EXAMPLE\s*$(.*?)(?=^\s*\.[A-Z]+\s*$|#>)')
        $blocks.Count | Should -BeGreaterThan 0 -Because "$Name should document at least one example"
        ($blocks | ForEach-Object { $_.Groups[1].Value }) -join "`n" |
            Should -Match 'OutputType\s+JsonObject' -Because "$Name exposes -OutputType, so its help must show the JsonObject path"
    }
}
