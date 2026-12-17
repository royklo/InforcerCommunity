# V1.SharePoint.Tests.ps1
# Get-InforcerSharePointSite (v1 only). Fixtures are anonymised; no network calls.

BeforeAll {
    Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
    Import-Module (Join-Path $PSScriptRoot '../module/InforcerCommunity.psd1') -Force
    $script:T1 = '00000000-0000-0000-0000-000000000001'
    $script:T2 = '00000000-0000-0000-0000-000000000002'

    function global:Set-SpSession {
        param([switch]$Beta)
        & (Get-Module InforcerCommunity) {
            param($Beta)
            $script:InforcerTenantListCache = $null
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

    function global:Set-SpRoute {
        param([bool]$OneDrivesHidden = $false, [int]$Status = 200)
        $global:SpCalls = [System.Collections.Generic.List[object]]::new()
        $global:SpHidden = $OneDrivesHidden.ToString().ToLowerInvariant()
        $global:SpStatus = $Status
        Mock -ModuleName InforcerCommunity Invoke-InforcerHttpRequest {
            $global:SpCalls.Add([pscustomobject]@{ Uri = [string]$Request.Uri; Method = $Request.Method })
            if ($global:SpStatus -ne 200) {
                return [pscustomobject]@{ StatusCode = $global:SpStatus; Body = ('{"title":"SharePoint not scanned yet","status":409,"type":"urn:inforcer:problem:sharepoint-tenant-not-scanned"}' | ConvertFrom-Json); Headers = @{} }
            }
            $site = '{"id":"00000000-0000-0000-0000-0000000000s1","sharePointSiteId":"contoso.sharepoint.com,1,2","url":"https://contoso.sharepoint.com/sites/Finance","title":"Finance","siteType":"team","subsite":false,"hubSite":false,"teamsConnected":true,"createdAt":"2026-01-02T00:00:00Z","lastActivityAt":null,"storageUsedBytes":13281820672,"storageQuotaBytes":null,"externalSharing":true,"exceptionCount":14,"linkCount":9,"anyoneLinkCount":2,"guestCount":3,"usersWithAccessCount":41,"lastScannedAt":"2026-12-16T03:12:40Z"}'
            $json = if ($Request.Uri -match 'continuationToken=p2') {
                '{"sites":[' + ($site -replace 'Finance', 'HR') + '],"lastScanAt":"2026-12-16T03:00:00Z","oneDrivesHidden":' + $global:SpHidden + ',"continuationToken":null}'
            } else {
                '{"sites":[' + $site + '],"lastScanAt":"2026-12-16T03:00:00Z","oneDrivesHidden":' + $global:SpHidden + ',"continuationToken":"p2"}'
            }
            [pscustomobject]@{ StatusCode = 200; Body = ($json | ConvertFrom-Json -Depth 100); Headers = @{} }
        }
    }
}

AfterAll {
    foreach ($f in 'Set-SpSession', 'Set-SpRoute') { Remove-Item "function:global:$f" -ErrorAction SilentlyContinue }
    Remove-Variable -Name SpCalls, SpHidden, SpStatus -Scope Global -ErrorAction SilentlyContinue
    & (Get-Module InforcerCommunity) { $script:InforcerSession = $null; $script:InforcerTenantListCache = $null }
}

Describe 'Get-InforcerSharePointSite' {
    It 'pages through the sites with the filters in the query and types the output' {
        Set-SpSession; Set-SpRoute
        $r = @(Get-InforcerSharePointSite -TenantId $script:T1 -Search 'fin ance' -SiteType team -WarningVariable w -ErrorVariable e)
        $e | Should -BeNullOrEmpty
        $w | Should -BeNullOrEmpty
        $r.Count | Should -Be 2
        $r[1].title | Should -Be 'HR'
        $r[0].PSObject.TypeNames[0] | Should -Be 'InforcerCommunity.SharePointSite'
        $r[0].PSObject.Properties['TenantId'] | Should -BeNullOrEmpty
        $global:SpCalls[0].Uri | Should -Be "https://api.example.invalid/v1/tenants/$($script:T1)/sharePoint/sites?pageSize=200&search=fin%20ance&siteType=team"
        $global:SpCalls[1].Uri | Should -Match 'continuationToken=p2'
    }

    It 'streams, so Select-Object -First 1 reads one page' {
        Set-SpSession; Set-SpRoute
        $r = @(Get-InforcerSharePointSite -TenantId $script:T1 | Select-Object -First 1)
        $r.Count | Should -Be 1
        $global:SpCalls.Count | Should -Be 1
    }

    It 'caps the page at -MaxResults' {
        Set-SpSession; Set-SpRoute
        $r = @(Get-InforcerSharePointSite -TenantId $script:T1 -MaxResults 1)
        $r.Count | Should -Be 1
        $global:SpCalls.Count | Should -Be 1
        $global:SpCalls[0].Uri | Should -Match 'pageSize=1$'
    }

    It 'warns once when the OneDrives are left out' {
        Set-SpSession; Set-SpRoute -OneDrivesHidden $true
        $null = Get-InforcerSharePointSite -TenantId $script:T1 -WarningVariable w -WarningAction SilentlyContinue
        @($w).Count | Should -Be 1
        "$($w[0])" | Should -Match 'OneDrive'
    }

    It 'warns about left-out OneDrives also when the pipeline stops after one site' {
        Set-SpSession; Set-SpRoute -OneDrivesHidden $true
        $null = Get-InforcerSharePointSite -TenantId $script:T1 -WarningVariable w -WarningAction SilentlyContinue | Select-Object -First 1
        @($w).Count | Should -Be 1
    }

    It 'returns no JSON and no OneDrive warning when a later page fails' {
        Set-SpSession; Set-SpRoute -OneDrivesHidden $true
        Mock -ModuleName InforcerCommunity Invoke-InforcerHttpRequest {
            if ($Request.Uri -match 'continuationToken=p2') {
                return [pscustomobject]@{ StatusCode = 500; Body = ('{"title":"Server error","status":500}' | ConvertFrom-Json); Headers = @{} }
            }
            [pscustomobject]@{ StatusCode = 200; Body = ('{"sites":[{"id":"s1","title":"Finance","siteType":"team"}],"oneDrivesHidden":true,"continuationToken":"p2"}' | ConvertFrom-Json); Headers = @{} }
        }
        $json = Get-InforcerSharePointSite -TenantId $script:T1 -OutputType JsonObject -WarningVariable w -WarningAction SilentlyContinue -ErrorVariable e -ErrorAction SilentlyContinue
        $json | Should -BeNullOrEmpty
        $w | Should -BeNullOrEmpty
        @($e | Where-Object { "$_" -match '500' }).Count | Should -Be 1
    }

    It 'sends -SiteType in lowercase, as the API expects' {
        Set-SpSession; Set-SpRoute
        $null = Get-InforcerSharePointSite -TenantId $script:T1 -SiteType Team -MaxResults 1
        $global:SpCalls[0].Uri | Should -BeLikeExactly '*siteType=team*'
    }

    It 'adds TenantId to piped tenants and returns one JSON array' {
        Set-SpSession; Set-SpRoute
        $json = [pscustomobject]@{ MsTenantId = $script:T1 }, [pscustomobject]@{ MsTenantId = $script:T2 } | Get-InforcerSharePointSite -OutputType JsonObject
        $a = @($json | ConvertFrom-Json)
        $a.Count | Should -Be 4
        ($a.TenantId | Select-Object -Unique) | Should -Be @($script:T1, $script:T2)
    }

    It 'passes a 409 (tenant not scanned yet) on to -ErrorVariable once' {
        Set-SpSession; Set-SpRoute -Status 409
        $r = Get-InforcerSharePointSite -TenantId $script:T1 -ErrorVariable e -ErrorAction SilentlyContinue
        $r | Should -BeNullOrEmpty
        @($e | Where-Object { "$_" -match '409' }).Count | Should -Be 1
        { Get-InforcerSharePointSite -TenantId $script:T1 -ErrorAction Stop } | Should -Throw '*409*'
    }

    It 'refuses an empty -Search and an unknown -SiteType before any request' {
        Set-SpSession; Set-SpRoute
        { Get-InforcerSharePointSite -TenantId $script:T1 -Search '' -ErrorAction Stop } | Should -Throw -ErrorId 'ParameterArgumentValidationError*'
        { Get-InforcerSharePointSite -TenantId $script:T1 -SiteType wiki -ErrorAction Stop } | Should -Throw -ErrorId 'ParameterArgumentValidationError*'
        $global:SpCalls.Count | Should -Be 0
    }

    It 'stops with RequiresApiClient on an API-key login, without a request' {
        Set-SpSession -Beta; Set-SpRoute
        $null = Get-InforcerSharePointSite -TenantId $script:T1 -ErrorVariable e -ErrorAction SilentlyContinue
        $e[0].FullyQualifiedErrorId | Should -Match '^RequiresApiClient'
        $global:SpCalls.Count | Should -Be 0
    }
}
