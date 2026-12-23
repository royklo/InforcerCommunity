# V1.BaselinePolicies.Tests.ps1
# Get-InforcerBaselinePolicies, its backup file, and Compare-InforcerEnvironments on baselines and backups.
# Fixtures are anonymised; no network calls.

BeforeAll {
    Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
    Import-Module (Join-Path $PSScriptRoot '../module/InforcerCommunity.psd1') -Force
    $script:B1 = '00000000-0000-0000-0000-0000000000b1'
    $script:B2 = '00000000-0000-0000-0000-0000000000b2'
    $script:T2 = '00000000-0000-0000-0000-000000000002'

    function global:Set-BpSession([switch]$None) {
        & (Get-Module InforcerCommunity) {
            param($None)
            $script:InforcerTenantListCache = $null; $script:InforcerBaselineListCache = $null
            $script:InforcerSession = if ($None) { $null } else { @{
                AuthMode = 'ClientCredentials'; ApiVersion = 'v1'; ApiHost = 'https://api.example.invalid'; BaseUrl = 'https://api.example.invalid'
                Region = 'uk'; ConnectedAt = Get-Date; ClientId = 'client-id-example'
                ClientSecret = (ConvertTo-SecureString 'client-secret-example-value' -AsPlainText -Force)
                AccessToken = (ConvertTo-SecureString 'access-token-example-value' -AsPlainText -Force)
                TokenExpiresAt = [datetime]::UtcNow.AddMinutes(50)
            } }
        } $None.IsPresent
    }
    # One Settings Catalog policy per baseline: same setting, value 1 in B1 and in the tenant, 2 in B2.
    function global:Get-BpSnapshot([string]$Baseline, [string]$Name, [int]$N) {
        '{"id":"00000000-0000-0000-0000-0000000000a' + $N + '","msTenantId":"00000000-0000-0000-0000-000000000002","policyId":"00000000-0000-0000-0000-0000000000c' + $N + '","name":"Win - Lock","friendlyName":null,"policyTypeName":"Intune Configuration Policies","product":"Intune","primaryGroup":"Windows","secondaryGroup":"Settings Catalog","platform":null,"operatingSystem":"Windows 10","tags":[],"baselineTags":[],"baselines":[{"id":"' + $Baseline + '","name":"' + $Name + '"}]}'
    }
    function global:Set-BpRoute {
        $global:BpCalls = [System.Collections.Generic.List[string]]::new()
        $global:BpEmpty = $false; $global:BpNoData = $false; $global:BpAlignment = $null; $global:BpExtra = $false
        Mock -ModuleName InforcerCommunity Import-InforcerSettingsCatalog { }
        Mock -ModuleName InforcerCommunity Invoke-InforcerHttpRequest {
            $uri = [string]$Request.Uri; $global:BpCalls.Add($uri); $status = 200
            $json = if ($uri -match '/v1/baselines$') {
                '{"baselines":[{"id":"00000000-0000-0000-0000-0000000000b1","name":"Old Baseline","members":[],"items":[]},{"id":"00000000-0000-0000-0000-0000000000b2","name":"New Baseline","members":[],"items":[]}]}'
            } elseif ($uri -match 'policySnapshots/search$') {
                $b = $Request.Body | ConvertFrom-Json
                $s = if ($global:BpEmpty) { '' } elseif ($b.baselineIds -contains '00000000-0000-0000-0000-0000000000b2') { Get-BpSnapshot $b.baselineIds[0] 'New Baseline' 2 } else { Get-BpSnapshot '00000000-0000-0000-0000-0000000000b1' 'Old Baseline' 1 }
                if ($global:BpExtra -and $b.msTenantIds) { $s += ',' + ((Get-BpSnapshot '00000000-0000-0000-0000-0000000000b9' 'Other' 3) -replace 'Win - Lock', 'Other policy') }
                '{"policySnapshots":[' + $s + '],"continuationToken":null}'
            } elseif ($uri -match 'policySnapshots/policyData$') {
                $id = ($Request.Body | ConvertFrom-Json).ids[0]
                if ($global:BpNoData) { '{"policySnapshots":[],"notFoundIds":["' + $id + '"],"failedIds":[]}' }
                else { '{"policySnapshots":[{"id":"' + $id + '","policy":{"id":"x","name":"Win - Lock","createdDateTime":"2026-01-02T03:04:05Z","settings":[{"settingInstance":{"@odata.type":"#microsoft.graph.deviceManagementConfigurationSimpleSettingInstance","settingDefinitionId":"example_lock_minutes","simpleSettingValue":{"value":' + $id.Substring(35) + '}}}]}}],"notFoundIds":[],"failedIds":[]}' }
            } elseif ($uri -match '/v1/tenants$') { '{"tenants":[{"msTenantId":"00000000-0000-0000-0000-000000000002","name":"Fabrikam","dnsName":"fabrikam.onmicrosoft.com"}]}'
            } elseif ($uri -match '/v1/tenants/[0-9a-f-]{36}$') { '{"msTenantId":"00000000-0000-0000-0000-000000000002","name":"Fabrikam","dnsName":"fabrikam.onmicrosoft.com","tags":[],"alignmentSummaries":[],"licenses":[]}'
            } elseif ($global:BpAlignment -and $uri -match 'alignmentDetails') { $global:BpAlignment
            } else { $status = 404; '{"title":"Not Found","status":404}' }
            [pscustomobject]@{ StatusCode = $status; Body = ($json | ConvertFrom-Json -Depth 100); Headers = @{} }
        }
    }
}

AfterAll {
    foreach ($f in 'Set-BpSession', 'Get-BpSnapshot', 'Set-BpRoute') { Remove-Item "function:global:$f" -ErrorAction SilentlyContinue }
    Remove-Variable -Name BpCalls, BpEmpty, BpNoData, BpAlignment, BpExtra -Scope Global -ErrorAction SilentlyContinue
    & (Get-Module InforcerCommunity) { $script:InforcerSession = $null; $script:InforcerTenantListCache = $null; $script:InforcerBaselineListCache = $null }
}

Describe 'Get-InforcerBaselinePolicies' {
    BeforeEach { Set-BpSession; Set-BpRoute }

    It 'returns the policies with settings, by id and by name, and writes nothing' {
        foreach ($b in $script:B1, 'Old Baseline') {
            $r = @(Get-InforcerBaselinePolicies -BaselineId $b)
            $r.Count | Should -Be 1
            $r[0].policyData.settings.Count | Should -Be 1
            $r[0].PSObject.TypeNames[0] | Should -Be 'InforcerCommunity.Policy'
            $r[0].PolicyName | Should -Be 'Win - Lock'
        }
        (Get-InforcerBaselinePolicies -BaselineId $script:B1 -OutputType JsonObject) | Should -Match '^\['
    }

    It 'saves a readable, dated backup and never overwrites one' {
        $f = Get-InforcerBaselinePolicies -BaselineId 'Old Baseline' -OutputPath "$TestDrive/new folder" 6>$null
        $f | Should -BeOfType [System.IO.FileInfo]
        $f.Name | Should -Match '^baseline-Old-Baseline-\d{4}-\d\d-\d\d-\d{6}\.json$'
        $j = Get-Content $f.FullName -Raw | ConvertFrom-Json -Depth 100
        $j.format | Should -Be 'InforcerBaselineBackup'
        $j.baseline.id | Should -Be $script:B1
        $j.policyCount | Should -Be 1
        $j.policies[0].policyData.settings[0].settingInstance.simpleSettingValue.value | Should -Be 1
        Mock -ModuleName InforcerCommunity Out-File { throw 'exists' }
        $null = Get-InforcerBaselinePolicies -BaselineId 'Old Baseline' -OutputPath $TestDrive -ErrorVariable e -ErrorAction SilentlyContinue 6>$null
        @($e | Where-Object FullyQualifiedErrorId -like 'BackupNotSaved*').Count | Should -Be 1
        Should -Invoke -ModuleName InforcerCommunity Out-File -ParameterFilter { $NoClobber }
    }

    It 'an empty baseline is an error and saves no file' {
        $global:BpEmpty = $true
        Get-InforcerBaselinePolicies -BaselineId $script:B1 -OutputPath "$TestDrive/empty" -ErrorVariable e -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        @($e | Where-Object FullyQualifiedErrorId -like 'BaselineEmpty*').Count | Should -Be 1
        Test-Path "$TestDrive/empty" | Should -BeFalse
    }

    It 'names a policy without settings in the warning and in the file' {
        $global:BpNoData = $true
        $f = Get-InforcerBaselinePolicies -BaselineId $script:B1 -OutputPath "$TestDrive/nodata" -WarningVariable w -WarningAction SilentlyContinue 6>$null
        "$w" | Should -Match 'Win - Lock'
        (Get-Content $f.FullName -Raw | ConvertFrom-Json -Depth 100).withoutSettings | Should -Match 'Win - Lock'
    }
}

Describe 'Compare-InforcerEnvironments on baselines and backups' {
    BeforeEach { Set-BpSession; Set-BpRoute }

    It 'compares two baselines without reading the tenant that owns them, and sees the different value' {
        $m = Compare-InforcerEnvironments -SourceBaselineId $script:B1 -DestinationBaselineId 'New Baseline' 6>$null
        $m.SourceName | Should -Be 'Old Baseline'
        $m.DestinationName | Should -Be 'New Baseline'
        $m.Counters.Conflicting | Should -Be 1
        $m.AlignmentScore | Should -Be 0
        @($global:BpCalls | Where-Object { $_ -match '/tenants/' }).Count | Should -Be 0
    }

    It 'a backup gives the same result as the live baseline, also with no session for two backups' {
        $old = (Get-InforcerBaselinePolicies -BaselineId $script:B1 -OutputPath "$TestDrive/same" 6>$null).FullName
        $new = (Get-InforcerBaselinePolicies -BaselineId $script:B2 -OutputPath $TestDrive 6>$null).FullName
        (Compare-InforcerEnvironments -SourceBackupPath $old -DestinationBaselineId $script:B2 6>$null).Counters.Conflicting | Should -Be 1
        Set-BpSession -None
        $m = Compare-InforcerEnvironments -SourceBackupPath $old -DestinationBackupPath $new 6>$null
        $m.Counters.Conflicting | Should -Be 1
        $m.DestinationName | Should -Be 'New Baseline'
        (Compare-InforcerEnvironments -SourceBackupPath $old -DestinationBackupPath $old 6>$null).AlignmentScore | Should -Be 100
    }

    It 'reads a tenant from snapshots too when the other side is a baseline' {
        $m = Compare-InforcerEnvironments -SourceBaselineId $script:B1 -DestinationTenantId $script:T2 3>$null 6>$null
        $m.DestinationName | Should -Be 'Fabrikam'
        $m.Counters.Matched | Should -Be 1
        @($global:BpCalls | Where-Object { $_ -match '/tenants/[^/]+/policies$' }).Count | Should -Be 0
    }

    It 'refuses a truncated backup, another file, and a backup combined with a baseline' {
        $f = (Get-InforcerBaselinePolicies -BaselineId $script:B1 -OutputPath "$TestDrive/refuse" 6>$null).FullName
        $j = Get-Content $f -Raw | ConvertFrom-Json -Depth 100; $j.policyCount = 9
        $j | ConvertTo-Json -Depth 100 | Set-Content "$TestDrive/short.json"; '{"a":1}' | Set-Content "$TestDrive/other.json"
        foreach ($c in @{ P = 'short.json'; E = 'BackupIncomplete*' }, @{ P = 'other.json'; E = 'BackupNotSupported*' }, @{ P = 'gone.json'; E = 'BackupNotReadable*' }) {
            $e = InModuleScope InforcerCommunity -Parameters @{ P = "$TestDrive/$($c.P)" } { param($P) $null = Get-InforcerSnapshotDocData -BackupPath $P -ErrorVariable e -ErrorAction SilentlyContinue; , $e }
            @($e | Where-Object FullyQualifiedErrorId -like $c.E).Count | Should -Be 1
        }
        $null = Compare-InforcerEnvironments -SourceBackupPath $f -SourceBaselineId $script:B1 -DestinationBaselineId $script:B2 -ErrorVariable e2 -ErrorAction SilentlyContinue 6>$null
        @($e2 | Where-Object FullyQualifiedErrorId -like 'BackupWithTenantOrBaseline*').Count | Should -Be 1
    }

    It 'the agent file holds every policy of a tenant, also when the report is scoped to the source baseline' {
        $global:BpExtra = $true
        $global:BpAlignment = '{"baseline":{"id":"00000000-0000-0000-0000-0000000000b1","name":"Old Baseline"},"alignmentScore":100,"metrics":{},"policies":{"matched":[{"id":"00000000-0000-0000-0000-0000000000c1","displayName":"Win - Lock","product":"Intune","tenantPolicies":[{"id":"00000000-0000-0000-0000-0000000000c1"}]}],"matchedWithAcceptedDeviations":[],"deviated":[],"missingFromTenant":[],"additionalInTenant":[]}}'
        $null = Compare-InforcerEnvironments -SourceBaselineId $script:B1 -DestinationTenantId $script:T2 -AgentFile "$TestDrive/tenant.json" 3>$null 6>$null
        @($global:BpCalls | Where-Object { $_ -match 'alignmentDetails' }).Count | Should -Be 1
        (Get-Content "$TestDrive/tenant.json" -Raw | ConvertFrom-Json -Depth 100).to.policyCount | Should -Be 2
    }

    It 'writes the agent file, and refuses it together with a filter' {
        $null = Compare-InforcerEnvironments -SourceBaselineId $script:B1 -DestinationBaselineId $script:B2 -AgentFile "$TestDrive/agent.json" 6>$null
        $j = Get-Content "$TestDrive/agent.json" -Raw | ConvertFrom-Json -Depth 100
        $j.from.name | Should -Be 'Old Baseline'
        $j.counts.different | Should -Be 1
        $null = Compare-InforcerEnvironments -SourceBaselineId $script:B1 -DestinationBaselineId $script:B2 -AgentFile "$TestDrive/no.json" -ExcludeOS macOS -ErrorVariable e -ErrorAction SilentlyContinue 6>$null
        @($e | Where-Object FullyQualifiedErrorId -like 'AgentFileWithFilter*').Count | Should -Be 1
        Test-Path "$TestDrive/no.json" | Should -BeFalse
    }
}

Describe 'A baseline that is compared' -Tag 'Review3' {
    It 'has the names inforcer gives, as in a tenant or a backup' {
        Set-BpSession; Set-BpRoute
        $policy = InModuleScope InforcerCommunity -Parameters @{ B = $script:B1 } { param($B) (Get-InforcerSnapshotDocData -BaselineId $B).Policies[0] }
        $policy.displayName | Should -Be 'Win - Lock'; $policy.PSObject.Properties.Name | Should -Contain 'friendlyName'; $policy.PSObject.Properties.Name | Should -Not -Contain 'PolicyName'
    }
}
