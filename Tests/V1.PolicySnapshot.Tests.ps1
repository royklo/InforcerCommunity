# V1.PolicySnapshot.Tests.ps1
# Get-InforcerPolicySnapshot (v1 only). Fixtures are anonymised; no network calls.

BeforeAll {
    Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
    Import-Module (Join-Path $PSScriptRoot '../module/InforcerCommunity.psd1') -Force

    $script:T1 = '00000000-0000-0000-0000-000000000001'
    $script:T2 = '00000000-0000-0000-0000-000000000002'
    $script:B1 = '00000000-0000-0000-0000-0000000000b1'

    function global:Set-SnapSession {
        param([switch]$Beta)
        & (Get-Module InforcerCommunity) {
            param($Beta)
            $script:InforcerTenantListCache = $null
            $script:InforcerBaselineListCache = $null
            $script:InforcerSession = @{
                AuthMode = $(if ($Beta) { 'ApiKey' } else { 'ClientCredentials' }); ApiVersion = $(if ($Beta) { 'beta' } else { 'v1' })
                ApiHost = 'https://api.example.invalid'; BaseUrl = 'https://api.example.invalid'; Region = 'uk'; ConnectedAt = Get-Date
                ApiKey = (ConvertTo-SecureString 'beta-test-key-value' -AsPlainText -Force)
                ClientId = 'client-id-example'
                ClientSecret = (ConvertTo-SecureString 'client-secret-example-value' -AsPlainText -Force)
                AccessToken = (ConvertTo-SecureString 'access-token-example-value' -AsPlainText -Force)
                TokenExpiresAt = [datetime]::UtcNow.AddMinutes(50)
            }
        } $Beta.IsPresent
    }

    function global:Set-SnapRoute {
        $global:SnapCalls = [System.Collections.Generic.List[object]]::new()
        Mock -ModuleName InforcerCommunity Invoke-InforcerHttpRequest {
            $global:SnapCalls.Add([pscustomobject]@{ Uri = [string]$Request.Uri; Method = $Request.Method; Body = $Request.Body })
            $json = if ($Request.Uri -match '/v1/baselines$') {
                '{"baselines":[{"id":"00000000-0000-0000-0000-0000000000b1","name":"Contoso Baseline","members":[],"items":[]}]}'
            } elseif ($Request.Body -and ($Request.Body | ConvertFrom-Json).continuationToken -eq 'p2') {
                '{"policySnapshots":[' + ($global:SnapJson -replace '"id":"0000', '"id":"1111') + '],"continuationToken":null}'
            } else {
                '{"policySnapshots":[' + $global:SnapJson + '],"continuationToken":"p2"}'
            }
            [pscustomobject]@{ StatusCode = 200; Body = ($json | ConvertFrom-Json -Depth 100); Headers = @{} }
        }
    }

    $global:SnapJson = '{"id":"00000000-0000-0000-0000-0000000000a1","msTenantId":"' + $script:T1 + '","policyId":"00000000-0000-0000-0000-0000000000c1","name":"Win - OneDrive","friendlyName":null,"policyTypeName":"Intune Configuration Policies","product":"Intune","primaryGroup":"Windows","secondaryGroup":"Settings Catalog","platform":null,"operatingSystem":"Windows 10","lastChangedTimestamp":"2026-06-25T23:17:31.443+01:00","lastVerifiedTimestamp":"2026-12-16T07:20:09.72+00:00","tags":[],"baselineTags":[{"baselineId":"' + $script:B1 + '","name":"Pilot","description":null}],"baselines":[{"id":"' + $script:B1 + '","name":"Contoso Baseline","alignAssignments":false}]}'
}

AfterAll {
    foreach ($f in 'Set-SnapSession', 'Set-SnapRoute') { Remove-Item "function:global:$f" -ErrorAction SilentlyContinue }
    Remove-Variable -Name SnapCalls, SnapJson -Scope Global -ErrorAction SilentlyContinue
    & (Get-Module InforcerCommunity) { $script:InforcerSession = $null; $script:InforcerTenantListCache = $null; $script:InforcerBaselineListCache = $null }
}

Describe 'Get-InforcerPolicySnapshot' {
    It 'sends every filter in the body, follows the continuation token and types the output' {
        Set-SnapSession; Set-SnapRoute
        $r = @(Get-InforcerPolicySnapshot -TenantId $script:T1 -BaselineId $script:B1 -Tag Core -BaselineTag Pilot -PolicyTypeName 'Intune Configuration Policies' `
                -Product Intune -PrimaryGroup Windows -SecondaryGroup 'Settings Catalog' -Platform Windows -OperatingSystem 'Windows 10' -ErrorVariable e)
        $e | Should -BeNullOrEmpty
        $r.Count | Should -Be 2
        $r[0].PSObject.TypeNames[0] | Should -Be 'InforcerCommunity.PolicySnapshot'
        $r[0].baselines[0].name | Should -Be 'Contoso Baseline'
        $global:SnapCalls.Count | Should -Be 2
        $global:SnapCalls[0].Method | Should -Be 'POST'
        $global:SnapCalls[0].Uri | Should -Be 'https://api.example.invalid/v1/policySnapshots/search'
        $b = $global:SnapCalls[0].Body | ConvertFrom-Json
        $b.msTenantIds | Should -Be @($script:T1)
        $b.baselineIds | Should -Be @($script:B1)
        $b.tags | Should -Be @('Core')
        $b.baselineTags | Should -Be @('Pilot')
        foreach ($list in 'msTenantIds', 'baselineIds', 'tags', 'baselineTags') { $global:SnapCalls[0].Body | Should -Match ('"' + $list + '":\[') }
        $b.policyTypeName | Should -BeExactly 'Intune Configuration Policies'
        $b.product | Should -BeExactly 'Intune'
        $b.primaryGroup | Should -BeExactly 'Windows'
        $b.secondaryGroup | Should -BeExactly 'Settings Catalog'
        $b.platform | Should -BeExactly 'Windows'
        $b.operatingSystem | Should -BeExactly 'Windows 10'
        $b.pageSize | Should -Be 100
        ($global:SnapCalls[1].Body | ConvertFrom-Json).continuationToken | Should -Be 'p2'
    }

    It 'sends no filter by default and caps the page at -MaxResults' {
        Set-SnapSession; Set-SnapRoute
        $r = @(Get-InforcerPolicySnapshot -MaxResults 1)
        $r.Count | Should -Be 1
        $global:SnapCalls.Count | Should -Be 1
        $b = $global:SnapCalls[0].Body | ConvertFrom-Json
        @($b.PSObject.Properties.Name) | Should -Be @('pageSize')
        $b.pageSize | Should -Be 1
    }

    It 'resolves a baseline name once and leaves a GUID alone' {
        Set-SnapSession; Set-SnapRoute
        $null = Get-InforcerPolicySnapshot -BaselineId 'contoso baseline', $script:B1 -MaxResults 1
        @($global:SnapCalls | Where-Object Uri -Match '/baselines$').Count | Should -Be 1
        ($global:SnapCalls[-1].Body | ConvertFrom-Json).baselineIds | Should -Be @($script:B1)

        Set-SnapRoute
        $null = Get-InforcerPolicySnapshot -BaselineId $script:B1 -MaxResults 1
        @($global:SnapCalls | Where-Object Uri -Match '/baselines$').Count | Should -Be 0
    }

    It 'stops with InvalidBaselineId on an unknown baseline name, before searching' {
        Set-SnapSession; Set-SnapRoute
        $null = Get-InforcerPolicySnapshot -BaselineId 'No Such Baseline' -ErrorVariable e -ErrorAction SilentlyContinue
        @($e | Where-Object { $_.FullyQualifiedErrorId -like 'InvalidBaselineId*' }).Count | Should -Be 1
        @($global:SnapCalls | Where-Object Uri -Match 'policySnapshots').Count | Should -Be 0
    }

    It 'searches piped tenants in one request' {
        Set-SnapSession; Set-SnapRoute
        $null = [pscustomobject]@{ MsTenantId = $script:T1 }, [pscustomobject]@{ MsTenantId = $script:T2 } | Get-InforcerPolicySnapshot -MaxResults 1
        $global:SnapCalls.Count | Should -Be 1
        ($global:SnapCalls[0].Body | ConvertFrom-Json).msTenantIds | Should -Be @($script:T1, $script:T2)
    }

    It 'never widens to every tenant on <Name>' -ForEach @(
        @{ Name = 'an empty -TenantId'; Call = { Get-InforcerPolicySnapshot -TenantId '' -ErrorVariable e -ErrorAction SilentlyContinue; $e }; ExpectError = $true }
        @{ Name = 'a -TenantId of only empty values'; Call = { Get-InforcerPolicySnapshot -TenantId @('', $null) -ErrorVariable e -ErrorAction SilentlyContinue; $e }; ExpectError = $true }
        @{ Name = 'an empty pipeline'; Call = { @() | Where-Object { $false } | Get-InforcerPolicySnapshot }; ExpectError = $false }
    ) {
        Set-SnapSession; Set-SnapRoute
        $errors = & $Call
        $global:SnapCalls.Count | Should -Be 0
        if ($ExpectError) { $errors[0].FullyQualifiedErrorId | Should -Match '^InvalidTenantId' } else { $errors | Should -BeNullOrEmpty }
    }

    It 'refuses an empty <Name> instead of searching everything' -ForEach @(
        @{ Name = '-BaselineId'; Splat = @{ BaselineId = '' } }
        @{ Name = '-Product'; Splat = @{ Product = '' } }
        @{ Name = '-Product $null'; Splat = @{ Product = $null } }
        @{ Name = '-PolicyTypeName'; Splat = @{ PolicyTypeName = '' } }
        @{ Name = '-Tag @()'; Splat = @{ Tag = @() } }
        @{ Name = '-BaselineTag @()'; Splat = @{ BaselineTag = @() } }
    ) {
        Set-SnapSession; Set-SnapRoute
        { Get-InforcerPolicySnapshot @Splat -ErrorAction Stop } | Should -Throw -ErrorId 'ParameterArgumentValidationError*'
        $global:SnapCalls.Count | Should -Be 0
    }

    It 'stops after the first page when the pipeline asks for one snapshot' {
        Set-SnapSession; Set-SnapRoute
        $r = @(Get-InforcerPolicySnapshot | Select-Object -First 1)
        $r.Count | Should -Be 1
        $global:SnapCalls.Count | Should -Be 1
    }

    It 'resolves a baseline made after the session cached the list' {
        Set-SnapSession; Set-SnapRoute
        & (Get-Module InforcerCommunity) {
            $script:InforcerBaselineListCache = @{ Session = $script:InforcerSession; Baselines = @([pscustomobject]@{ id = '00000000-0000-0000-0000-0000000000b9'; name = 'Old Baseline' }) }
        }
        $null = Get-InforcerPolicySnapshot -BaselineId 'Contoso Baseline' -MaxResults 1 -ErrorVariable e -ErrorAction SilentlyContinue
        $e | Should -BeNullOrEmpty
        ($global:SnapCalls[-1].Body | ConvertFrom-Json).baselineIds | Should -Be @($script:B1)
    }

    It 'stops with TooManyTenants above the API limit of 1000, before searching' {
        Set-SnapSession; Set-SnapRoute
        $ids = 1..1001 | ForEach-Object { '00000000-0000-0000-0000-{0:d12}' -f $_ }
        $null = Get-InforcerPolicySnapshot -TenantId $ids -ErrorVariable e -ErrorAction SilentlyContinue
        $e[0].FullyQualifiedErrorId | Should -Match '^TooManyTenants'
        $global:SnapCalls.Count | Should -Be 0
    }

    It 'returns no JSON when the search fails on page <Page>' -ForEach @(
        @{ Page = 1 }
        @{ Page = 2 }
    ) {
        Set-SnapSession
        $global:FailPage = $Page
        Mock -ModuleName InforcerCommunity Invoke-InforcerHttpRequest {
            $second = $Request.Body -and ($Request.Body | ConvertFrom-Json).continuationToken -eq 'p2'
            if (($global:FailPage -eq 1) -or $second) {
                return [pscustomobject]@{ StatusCode = 403; Body = ('{"title":"Forbidden","status":403}' | ConvertFrom-Json); Headers = @{} }
            }
            [pscustomobject]@{ StatusCode = 200; Body = ('{"policySnapshots":[' + $global:SnapJson + '],"continuationToken":"p2"}' | ConvertFrom-Json -Depth 100); Headers = @{} }
        }
        $json = Get-InforcerPolicySnapshot -OutputType JsonObject -ErrorVariable e -ErrorAction SilentlyContinue
        $json | Should -BeNullOrEmpty
        @($e | Where-Object { "$_" -match '403' }).Count | Should -Be 1
        Remove-Variable -Name FailPage -Scope Global
    }

    It 'reports a failed baseline list once, not as an unknown baseline, also under -ErrorAction <Action>' -ForEach @(
        @{ Action = 'SilentlyContinue' }
        @{ Action = 'Ignore' }
    ) {
        Set-SnapSession
        $global:SnapCalls = [System.Collections.Generic.List[object]]::new()
        Mock -ModuleName InforcerCommunity Invoke-InforcerHttpRequest {
            $global:SnapCalls.Add([pscustomobject]@{ Uri = [string]$Request.Uri })
            [pscustomobject]@{ StatusCode = 500; Body = ('{"title":"Server error","status":500}' | ConvertFrom-Json); Headers = @{} }
        }
        $null = Get-InforcerPolicySnapshot -BaselineId 'Contoso Baseline' -ErrorVariable e -ErrorAction $Action
        @($global:SnapCalls | Where-Object Uri -Match '/baselines$').Count | Should -Be 1
        if ($Action -eq 'SilentlyContinue') { @($e | Where-Object { "$_" -match '500' }).Count | Should -Be 1 }
        @($global:SnapCalls | Where-Object Uri -Match 'policySnapshots').Count | Should -Be 0
        @($e | Where-Object { $_.FullyQualifiedErrorId -like 'InvalidBaselineId*' }).Count | Should -Be 0
    }

    It 'returns one JSON array with -OutputType JsonObject' {
        Set-SnapSession; Set-SnapRoute
        $json = Get-InforcerPolicySnapshot -OutputType JsonObject
        $json | Should -BeOfType [string]
        $a = @($json | ConvertFrom-Json)
        $a.Count | Should -Be 2
        $a[0].baselineTags[0].name | Should -Be 'Pilot'
    }

    It 'stops with RequiresApiClient on an API-key login, without a request' {
        Set-SnapSession -Beta; Set-SnapRoute
        $null = Get-InforcerPolicySnapshot -ErrorVariable e -ErrorAction SilentlyContinue
        $e[0].FullyQualifiedErrorId | Should -Match '^RequiresApiClient'
        $global:SnapCalls.Count | Should -Be 0
    }
}

Describe 'Get-InforcerPolicySnapshot -IncludePolicyData' {
    BeforeAll {
        $global:PdIds = 1..30 | ForEach-Object { '00000000-0000-0000-0000-{0:d12}' -f $_ }
    }
    AfterAll { Remove-Variable -Name PdIds, PdCalls -Scope Global -ErrorAction SilentlyContinue }

    It 'asks for the JSON 25 ids at a time, adds it as policy and names what came back without it' {
        Set-SnapSession
        $global:PdCalls = [System.Collections.Generic.List[object]]::new()
        Mock -ModuleName InforcerCommunity Invoke-InforcerHttpRequest {
            $global:PdCalls.Add([pscustomobject]@{ Uri = [string]$Request.Uri; Body = $Request.Body })
            if ($Request.Uri -match '/policyData$') {
                $ids = @(($Request.Body | ConvertFrom-Json).ids)
                $found = @($ids | Where-Object { $_ -ne $global:PdIds[29] } | ForEach-Object { '{"id":"' + $_ + '","policy":{"displayName":"P ' + $_.Substring(24) + '","state":"enabled"}}' })
                $nf = if ($ids -contains $global:PdIds[29]) { '"' + $global:PdIds[29] + '"' } else { '' }
                $json = '{"policySnapshots":[' + ($found -join ',') + '],"notFoundIds":[' + $nf + '],"failedIds":[]}'
            } else {
                $json = '{"policySnapshots":[' + (($global:PdIds | ForEach-Object { '{"id":"' + $_ + '","msTenantId":"00000000-0000-0000-0000-000000000001","name":"x","tags":[],"baselineTags":[],"baselines":[]}' }) -join ',') + '],"continuationToken":null}'
            }
            [pscustomobject]@{ StatusCode = 200; Body = ($json | ConvertFrom-Json -Depth 100); Headers = @{} }
        }
        $r = @(Get-InforcerPolicySnapshot -IncludePolicyData -WarningVariable w -WarningAction SilentlyContinue)
        $r.Count | Should -Be 30
        $r[0].policy.state | Should -Be 'enabled'
        $r[29].policy | Should -BeNullOrEmpty
        $data = @($global:PdCalls | Where-Object Uri -Match '/policyData$')
        $data.Count | Should -Be 2
        @(($data[0].Body | ConvertFrom-Json).ids).Count | Should -Be 25
        @(($data[1].Body | ConvertFrom-Json).ids).Count | Should -Be 5
        @($w).Count | Should -Be 1
        "$($w[0])" | Should -Match $global:PdIds[29]
    }

    It 'returns nothing and one error when the policy JSON request fails, also under -ErrorAction <Action>' -ForEach @(
        @{ Action = 'SilentlyContinue' }
        @{ Action = 'Ignore' }
    ) {
        Set-SnapSession
        Mock -ModuleName InforcerCommunity Invoke-InforcerHttpRequest {
            if ($Request.Uri -match '/policyData$') {
                return [pscustomobject]@{ StatusCode = 403; Body = ('{"title":"Forbidden","status":403}' | ConvertFrom-Json); Headers = @{} }
            }
            [pscustomobject]@{ StatusCode = 200; Body = ('{"policySnapshots":[{"id":"00000000-0000-0000-0000-000000000001","name":"x","tags":[],"baselineTags":[],"baselines":[]}],"continuationToken":null}' | ConvertFrom-Json); Headers = @{} }
        }
        $r = @(Get-InforcerPolicySnapshot -IncludePolicyData -ErrorVariable e -ErrorAction $Action)
        $r.Count | Should -Be 0
        if ($Action -eq 'SilentlyContinue') { @($e | Where-Object { "$_" -match '403' }).Count | Should -Be 1 }
    }

    It 'makes no policy JSON request without the switch' {
        Set-SnapSession; Set-SnapRoute
        $null = Get-InforcerPolicySnapshot
        @($global:SnapCalls | Where-Object Uri -Match '/policyData$').Count | Should -Be 0
    }
}
