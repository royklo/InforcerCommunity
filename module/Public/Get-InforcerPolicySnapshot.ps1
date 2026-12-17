function Get-InforcerPolicySnapshot {
    <#
    .SYNOPSIS
        Searches inforcer's latest snapshot of each policy across tenants, with its category, tags and baselines.

        Required API scope(s): none; the API-key (beta) API has no policy snapshot search.
        Required permission: View on Tenants > Backup & Restore (sets the tenants searched); Intune policies
        also need View on Tenants > Intune Assignments, every other product View on Tenants > Policies (API client).

    .DESCRIPTION
        POST /policySnapshots/search, every page. Returns each policy's metadata (name, policyTypeName,
        product, primaryGroup, secondaryGroup, platform, operatingSystem, lastChangedTimestamp,
        lastVerifiedTimestamp), its own tags, the baselineTags it takes from its tenant's baselines and the
        baselines it belongs to. With -IncludePolicyData also the policy's settings, without its assignments. Unlike Get-InforcerTenantPolicies on v1, the search
        returns Intune policies. It reads the copy inforcer stored at its last backup, not Microsoft, so it is
        faster than Get-InforcerTenantPolicies and searches across tenants, but a policy changed since then
        shows its earlier state; lastVerifiedTimestamp gives the age of each snapshot.

        Every filter is optional. Text filters match the whole value and ignore case; an unknown
        -PolicyTypeName is an error, an unknown category value returns nothing. Several values in one filter match any of
        them; different filters must all match. Snapshots come grouped by tenant, in no particular order.
        Policies the API client may not read are left out silently, so a missing product can be a
        permission gap rather than absent policies.

        Needs a login with an API client (Connect-Inforcer -ClientId -ClientSecret); an API-key login
        gets the error RequiresApiClient.

    .PARAMETER Format
        Raw (default).

    .PARAMETER TenantId
        Only snapshots of these tenants: Microsoft tenant ID (GUID) or tenant name. Supports pipeline input;
        piped tenants are searched in one request. Leave it out to search every tenant; a -TenantId with only empty
        values is refused (InvalidTenantId), an empty value next to others is skipped, and an empty pipeline returns nothing.
        At most 1000 tenants per search, as the API allows; more is refused (TooManyTenants).

    .PARAMETER BaselineId
        Only policies in at least one of these baselines: baseline GUID or name (up to 100). Only a baseline
        tenant's policies belong to baselines. Can trail a change to a baseline by up to a day.

    .PARAMETER Tag
        Only policies with at least one of these policy tags in their own tenant, by name.

    .PARAMETER BaselineTag
        Only policies with at least one of these tags taken from their tenant's baselines, by name.

    .PARAMETER PolicyTypeName
        Only this policy type, by inforcer's full name for it (policyTypeName in Get-InforcerTenantPolicies),
        such as 'Conditional Access Policy'. An unknown name is an error.

    .PARAMETER Product
        Only policies whose category has this product, such as Intune or Entra.

    .PARAMETER PrimaryGroup
        Only policies whose category has this primary group, such as Windows or Conditional Access.

    .PARAMETER SecondaryGroup
        Only policies whose category has this secondary group, such as Settings Catalog.

    .PARAMETER Platform
        Only policies whose category has this platform.

    .PARAMETER OperatingSystem
        Only policies whose category has this operating system, such as 'Windows 10' or MacOS.

    .PARAMETER IncludePolicyData
        Adds each policy's JSON as policy, from POST /policySnapshots/policyData (25 snapshots per request): the
        policy as inforcer last captured it, without its assignments. Snapshots whose JSON is missing or could
        not be read are named in a warning and have no policy. All snapshots are collected first.

    .PARAMETER MaxResults
        Stop after this many snapshots. 0 = no limit (default).

    .PARAMETER OutputType
        PowerShellObject (default) or JsonObject. JSON output is an array and uses Depth 100; a failed search page
        writes its error and returns no JSON.

    .EXAMPLE
        Get-InforcerPolicySnapshot -TenantId 'Contoso' -Product Intune

        Every Intune policy in Contoso, with its category and tags.

    .EXAMPLE
        Get-InforcerPolicySnapshot -PolicyTypeName 'Conditional Access Policy' |
            Group-Object msTenantId | Select-Object Name, Count

        How many Conditional Access policies each tenant has.

    .EXAMPLE
        Get-InforcerPolicySnapshot -BaselineId 'Contoso Baseline' -BaselineTag Pilot

        The policies in one baseline that carry the baseline tag Pilot.

    .EXAMPLE
        Get-InforcerPolicySnapshot -TenantId 'Contoso' -PolicyTypeName 'Conditional Access Policy' -IncludePolicyData |
            ForEach-Object { $_.policy.state }

        The state of every Conditional Access policy in Contoso.

    .EXAMPLE
        Get-InforcerPolicySnapshot -TenantId 'Contoso' -OutputType JsonObject | Set-Content snapshots.json

        The snapshots as a JSON array.

    .OUTPUTS
        PSObject (InforcerCommunity.PolicySnapshot) or String (JSON array)

    .LINK
        https://github.com/royklo/InforcerCommunity/blob/main/docs/CMDLET-REFERENCE.md#get-inforcerpolicysnapshot

    .LINK
        Get-InforcerTenantPolicies
    #>
    [CmdletBinding()]
    [OutputType([PSObject], [string])]
    param(
        [Parameter(Mandatory = $false)]
        [ValidateSet('Raw')]
        [string]$Format = 'Raw',

        [Parameter(Mandatory = $false, ValueFromPipelineByPropertyName = $true)]
        [Alias('ClientTenantId', 'MsTenantId')]
        [object]$TenantId,

        [Parameter(Mandatory = $false)]
        [ValidateCount(1, 100)]
        [ValidateNotNullOrEmpty()]
        [string[]]$BaselineId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 32)]
        [string[]]$Tag,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [ValidateLength(1, 32)]
        [string[]]$BaselineTag,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$PolicyTypeName,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Product,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$PrimaryGroup,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$SecondaryGroup,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Platform,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$OperatingSystem,

        [Parameter(Mandatory = $false)]
        [switch]$IncludePolicyData,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$MaxResults = 0,

        [Parameter(Mandatory = $false)]
        [ValidateSet('PowerShellObject', 'JsonObject')]
        [string]$OutputType = 'PowerShellObject'
    )

    begin {
        $tenants = [System.Collections.Generic.List[string]]::new()
        $tenantGiven = $false
        $ready = $false
        if (-not (Test-InforcerSession)) {
            Write-Error -Message 'Not connected yet. Please run Connect-Inforcer first.' -ErrorId 'NotConnected' -Category ConnectionError
            return
        }
        if ($script:InforcerSession.ApiVersion -ne 'v1') {
            Write-Error -Message 'Policy snapshots need a login with an API client (Connect-Inforcer -ClientId -ClientSecret). The API-key (beta) API has no policy snapshot search.' -ErrorId 'RequiresApiClient' -Category InvalidOperation
            return
        }
        $ready = $true
    }

    process {
        if (-not $ready) { return }
        if ($PSBoundParameters.ContainsKey('TenantId')) { $tenantGiven = $true }
        foreach ($t in @($TenantId | Where-Object { $null -ne $_ -and "$_" -ne '' })) {
            try {
                $tenants.Add((Resolve-InforcerTenantId -TenantId $t))
            } catch {
                Write-Error -Message $_.Exception.Message -ErrorId 'InvalidTenantId' -Category InvalidArgument
                $ready = $false
                return
            }
        }
    }

    end {
        if (-not $ready) { return }

        # An empty -TenantId or an empty pipeline must not widen the search to every tenant.
        if (-not $tenants.Count -and ($tenantGiven -or $PSCmdlet.MyInvocation.ExpectingInput)) {
            if ($tenantGiven) { Write-Error -Message 'TenantId is empty. Pass a Microsoft tenant ID (GUID) or a tenant name, or leave -TenantId out to search every tenant.' -ErrorId 'InvalidTenantId' -Category InvalidArgument }
            return
        }

        $body = @{ pageSize = $(if ($MaxResults -gt 0 -and $MaxResults -lt 100) { $MaxResults } else { 100 }) }
        if ($tenants.Count) {
            $ids = @($tenants | Select-Object -Unique)
            if ($ids.Count -gt 1000) {
                Write-Error -Message "A search takes at most 1000 tenants; this one has $($ids.Count). Search in batches, or leave -TenantId out to search every tenant." -ErrorId 'TooManyTenants' -Category LimitsExceeded
                return
            }
            $body['msTenantIds'] = $ids
        }
        if ($BaselineId) {
            $baselineData = $null
            if (@($BaselineId | Where-Object { -not ($_ -as [guid]) }).Count) {
                # -Refresh: a baseline renamed this session; SilentlyContinue: -ErrorAction Ignore must not hide a failed list.
                $baselineData = @(Get-InforcerBaselineList -Refresh -ErrorAction SilentlyContinue -ErrorVariable listErr | ForEach-Object { $_ })
                foreach ($problem in @($listErr)) { $PSCmdlet.WriteError($problem) }
                if ($listErr) { return }
            }
            try {
                $body['baselineIds'] = @(@(foreach ($b in $BaselineId) { Resolve-InforcerBaselineId -BaselineId $b -BaselineData $baselineData }) | Select-Object -Unique)
            } catch {
                Write-Error -Message $_.Exception.Message -ErrorId 'InvalidBaselineId' -Category InvalidArgument
                return
            }
        }
        if ($Tag) { $body['tags'] = @($Tag) }
        if ($BaselineTag) { $body['baselineTags'] = @($BaselineTag) }
        foreach ($f in 'PolicyTypeName', 'Product', 'PrimaryGroup', 'SecondaryGroup', 'Platform', 'OperatingSystem') {
            if ($PSBoundParameters.ContainsKey($f)) {
                $body[$f.Substring(0, 1).ToLowerInvariant() + $f.Substring(1)] = $PSBoundParameters[$f]
            }
        }

        # A scriptblock streams each page, so `| Select-Object -First n` stops paging. Errors of a command piped
        # inside a function never reach the caller's -ErrorVariable: collect them and write them here.
        $pageErr = @()
        $snapshots = {
            Invoke-InforcerPagedRequest -Endpoint '/policySnapshots/search' -Method POST -Body $body -MaxResults $MaxResults -ErrorAction SilentlyContinue -ErrorVariable pageErr |
                ForEach-Object { $_.PSObject.TypeNames.Insert(0, 'InforcerCommunity.PolicySnapshot'); $_ }
        }
        if ($IncludePolicyData) {
            $all = @(. $snapshots)
            foreach ($problem in @($pageErr)) { $PSCmdlet.WriteError($problem) }
            if ($pageErr) { return }
            $missing = [System.Collections.Generic.List[string]]::new()
            for ($i = 0; $i -lt $all.Count; $i += 25) {
                $chunk = @($all[$i..([Math]::Min($i + 24, $all.Count - 1))])
                $answer = Invoke-InforcerApiRequest -Endpoint '/policySnapshots/policyData' -Method POST -PreserveStructure `
                    -Body (@{ ids = @($chunk.id) } | ConvertTo-Json -Depth 5 -Compress) -ErrorAction SilentlyContinue -ErrorVariable dataErr |
                    ForEach-Object { $_ }  # piped, so the error reaches the caller once, through WriteError below
                foreach ($problem in @($dataErr)) { $PSCmdlet.WriteError($problem) }
                if ($dataErr) { return }
                $byId = @{}
                foreach ($p in @($answer.policySnapshots)) { $byId["$($p.id)"] = $p.policy }
                foreach ($s in $chunk) {
                    $s | Add-Member -NotePropertyName policy -NotePropertyValue $byId["$($s.id)"] -Force
                }
                foreach ($id in @($answer.notFoundIds) + @($answer.failedIds)) { if ($id) { $missing.Add("$id") } }
            }
            if ($missing.Count) {
                Write-Warning "$($missing.Count) snapshot(s) came back without policy JSON (not stored, not readable for this API client, or a failed read that a retry may fix): $($missing -join ', ')"
            }
            if ($OutputType -eq 'JsonObject') { return ConvertTo-Json -InputObject $all -Depth 100 }
            return $all
        }
        if ($OutputType -eq 'JsonObject') {
            $json = ConvertTo-Json -InputObject @(. $snapshots) -Depth 100
            foreach ($problem in @($pageErr)) { $PSCmdlet.WriteError($problem) }
            if ($pageErr) { return }
            return $json
        }
        . $snapshots
        foreach ($problem in @($pageErr)) { $PSCmdlet.WriteError($problem) }
    }
}
