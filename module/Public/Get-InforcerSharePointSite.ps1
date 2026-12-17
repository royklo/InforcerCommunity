function Get-InforcerSharePointSite {
    <#
    .SYNOPSIS
        Lists a tenant's SharePoint sites and OneDrives as inforcer last scanned them, with counts of permission
        exceptions, sharing links and guests.

        Required API scope(s): none; the API-key (beta) API has no SharePoint endpoints.
        Required permission: not named in the spec (API client); OneDrives also need tenants:onedrive:view.

    .DESCRIPTION
        GET /tenants/{msTenantId}/sharePoint/sites, every page. Each site has its title, URL, siteType (team,
        communication, onedrive, other), whether it is a subsite, hub site or connected to Teams, storage, whether
        it allows external sharing, and inforcer's counts: exceptionCount (items that break inheritance),
        linkCount and anyoneLinkCount (sharing links), guestCount and usersWithAccessCount. Counts and details are
        null until inforcer has scanned the site. A subsite has no storage or last activity of its own.

        OneDrives are listed only when the API client holds tenants:onedrive:view on the tenant; otherwise the
        cmdlet warns that they were left out. A tenant that is not enrolled for SharePoint scans is not found
        (404); an enrolled tenant whose first scan has not finished is a 409.

        Needs a login with an API client (Connect-Inforcer -ClientId -ClientSecret); an API-key login gets the
        error RequiresApiClient.

    .PARAMETER Format
        Raw (default).

    .PARAMETER TenantId
        Tenant to list the sites of: Microsoft tenant ID (GUID) or tenant name. Supports pipeline input; each
        piped tenant is listed in turn and its sites get a TenantId property.

    .PARAMETER Search
        Only sites whose title or URL contains this text, ignoring case (up to 256 characters).

    .PARAMETER SiteType
        Only sites of this type: team, communication, other or onedrive. Sites whose type inforcer has not read
        yet are left out.

    .PARAMETER MaxResults
        Stop after this many sites per tenant. 0 = no limit (default).

    .PARAMETER OutputType
        PowerShellObject (default) or JsonObject. JSON output is an array and uses Depth 100.

    .EXAMPLE
        Get-InforcerSharePointSite -TenantId 'Contoso'

        Every SharePoint site and OneDrive in Contoso.

    .EXAMPLE
        Get-InforcerSharePointSite -TenantId 'Contoso' | Where-Object anyoneLinkCount -gt 0 |
            Sort-Object anyoneLinkCount -Descending | Select-Object title, url, anyoneLinkCount

        The sites with links anyone can use, most first.

    .EXAMPLE
        Get-InforcerSharePointSite -TenantId 'Contoso' -SiteType team -Search finance

        The team sites with "finance" in their title or URL.

    .EXAMPLE
        Get-InforcerSharePointSite -TenantId 'Contoso' -OutputType JsonObject | Set-Content sites.json

        The sites as a JSON array.

    .OUTPUTS
        PSObject (InforcerCommunity.SharePointSite) or String (JSON array)

    .LINK
        https://github.com/royklo/InforcerCommunity/blob/main/docs/CMDLET-REFERENCE.md#get-inforcersharepointsite

    .LINK
        Get-InforcerTenant
    #>
    [CmdletBinding()]
    [OutputType([PSObject], [string])]
    param(
        [Parameter(Mandatory = $false)]
        [ValidateSet('Raw')]
        [string]$Format = 'Raw',

        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('ClientTenantId', 'MsTenantId')]
        [object]$TenantId,

        [Parameter(Mandatory = $false)]
        [ValidateLength(1, 256)]
        [string]$Search,

        [Parameter(Mandatory = $false)]
        [ValidateSet('team', 'communication', 'other', 'onedrive')]
        [string]$SiteType,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$MaxResults = 0,

        [Parameter(Mandatory = $false)]
        [ValidateSet('PowerShellObject', 'JsonObject')]
        [string]$OutputType = 'PowerShellObject'
    )

    begin {
        $pipedJson = [System.Collections.Generic.List[object]]::new()
        $ready = $false
        if (-not (Test-InforcerSession)) {
            Write-Error -Message 'Not connected yet. Please run Connect-Inforcer first.' -ErrorId 'NotConnected' -Category ConnectionError
            return
        }
        if ($script:InforcerSession.ApiVersion -ne 'v1') {
            Write-Error -Message 'SharePoint sites need a login with an API client (Connect-Inforcer -ClientId -ClientSecret). The API-key (beta) API has no SharePoint endpoints.' -ErrorId 'RequiresApiClient' -Category InvalidOperation
            return
        }
        $ready = $true
    }

    process {
        if (-not $ready) { return }
        try {
            $resolvedTenantId = Resolve-InforcerTenantId -TenantId $TenantId
        } catch {
            Write-Error -Message $_.Exception.Message -ErrorId 'InvalidTenantId' -Category InvalidArgument
            return
        }
        $piped = $PSCmdlet.MyInvocation.ExpectingInput

        $query = @("pageSize=$(if ($MaxResults -gt 0 -and $MaxResults -lt 200) { $MaxResults } else { 200 })")
        if ($Search) { $query += 'search=' + [System.Uri]::EscapeDataString($Search) }
        if ($SiteType) { $query += "siteType=$($SiteType.ToLowerInvariant())" }
        $endpoint = "/tenants/$resolvedTenantId/sharePoint/sites?" + ($query -join '&')

        # Errors of a command piped inside a function never reach the caller's -ErrorVariable: collect them and write them here.
        # The scriptblock streams each page, so `| Select-Object -First n` stops paging.
        $last = $null
        $pageErr = @()
        $hiddenWarned = $false
        $sites = {
            Invoke-InforcerPagedRequest -Endpoint $endpoint -MaxResults $MaxResults -LastResponse ([ref]$last) -ErrorAction SilentlyContinue -ErrorVariable pageErr |
                ForEach-Object {
                    if ($OutputType -ne 'JsonObject') { . $warnHidden }  # before the first site, so `| Select-Object -First n` still warns
                    if ($piped) { $_.PSObject.Properties.Add([System.Management.Automation.PSNoteProperty]::new('TenantId', $resolvedTenantId)) }
                    $_.PSObject.TypeNames.Insert(0, 'InforcerCommunity.SharePointSite')
                    $_
                }
        }
        $warnHidden = {
            if (-not $hiddenWarned -and -not $pageErr -and $last -and $last.PSObject.Properties['oneDrivesHidden'] -and $last.oneDrivesHidden) {
                $hiddenWarned = $true
                Write-Warning "OneDrives of tenant $resolvedTenantId are left out: the API client lacks tenants:onedrive:view on it."
            }
        }

        if ($OutputType -eq 'JsonObject') {
            $all = @(. $sites)
            foreach ($problem in @($pageErr)) { $PSCmdlet.WriteError($problem) }
            if ($pageErr) { return }
            . $warnHidden
            if ($piped) { $pipedJson.AddRange([object[]]$all); return }
            return ConvertTo-Json -InputObject $all -Depth 100
        }
        . $sites
        foreach ($problem in @($pageErr)) { $PSCmdlet.WriteError($problem) }
        . $warnHidden
    }

    end {
        if ($ready -and $PSCmdlet.MyInvocation.ExpectingInput -and $OutputType -eq 'JsonObject') {
            ConvertTo-Json -InputObject @($pipedJson) -Depth 100
        }
    }
}
