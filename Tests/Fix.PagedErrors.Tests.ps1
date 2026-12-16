# Fix.PagedErrors.Tests.ps1
# An API error during paging must reach the caller's -ErrorVariable exactly once, and still stop under -ErrorAction Stop.

BeforeAll {
    Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
    Import-Module (Join-Path $PSScriptRoot '../module/InforcerCommunity.psd1') -Force
    & (Get-Module InforcerCommunity) {
        $script:InforcerTenantListCache = $null
        $script:InforcerSession = @{
            AuthMode = 'ClientCredentials'; ApiVersion = 'v1'
            ApiHost = 'https://api.example.invalid'; BaseUrl = 'https://api.example.invalid'; Region = 'uk'; ConnectedAt = Get-Date
            ClientId = 'client-id-example'
            ClientSecret = (ConvertTo-SecureString 'client-secret-example-value' -AsPlainText -Force)
            AccessToken = (ConvertTo-SecureString 'access-token-example-value' -AsPlainText -Force)
            TokenExpiresAt = [datetime]::UtcNow.AddMinutes(50)
        }
    }
    Mock -ModuleName InforcerCommunity Invoke-InforcerHttpRequest {
        [pscustomobject]@{ StatusCode = 403; Body = ('{"title":"Forbidden","status":403,"detail":"No permission"}' | ConvertFrom-Json); Headers = @{} }
    }
    $script:T1 = '00000000-0000-0000-0000-000000000001'
}

AfterAll {
    & (Get-Module InforcerCommunity) { $script:InforcerSession = $null; $script:InforcerTenantListCache = $null }
}

Describe 'Paged cmdlets pass an API error on to the caller' {
    It '<Name>' -ForEach @(
        @{ Name = 'Get-InforcerTdrThreat'; Splat = @{} }
        @{ Name = 'Get-InforcerTdrThreat -OutputType JsonObject'; Cmd = 'Get-InforcerTdrThreat'; Splat = @{ OutputType = 'JsonObject' } }
        @{ Name = 'Get-InforcerUser'; Splat = @{ TenantId = '00000000-0000-0000-0000-000000000001' } }
        @{ Name = 'Get-InforcerGroup'; Splat = @{ TenantId = '00000000-0000-0000-0000-000000000001' } }
        @{ Name = 'Get-InforcerGroup -Filter'; Cmd = 'Get-InforcerGroup'; Splat = @{ TenantId = '00000000-0000-0000-0000-000000000001'; Filter = 'Sales*' } }
        @{ Name = 'Get-InforcerGroup -OutputType JsonObject'; Cmd = 'Get-InforcerGroup'; Splat = @{ TenantId = '00000000-0000-0000-0000-000000000001'; OutputType = 'JsonObject' } }
        @{ Name = 'Get-InforcerAuditEvent'; Splat = @{ MaxResults = 1 } }
        @{ Name = 'Get-InforcerPolicySnapshot'; Splat = @{} }
        @{ Name = 'Get-InforcerPolicySnapshot -OutputType JsonObject'; Cmd = 'Get-InforcerPolicySnapshot'; Splat = @{ OutputType = 'JsonObject' } }
    ) {
        $cmd = if ($Cmd) { $Cmd } else { $Name }
        $null = & $cmd @Splat -ErrorVariable e -ErrorAction SilentlyContinue
        @($e | Where-Object { "$_" -match '403' }).Count | Should -Be 1
        { & $cmd @Splat -ErrorAction Stop } | Should -Throw '*403*'
    }
}
