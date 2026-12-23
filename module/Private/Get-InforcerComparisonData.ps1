function Get-InforcerComparisonData {
    <#
    .SYNOPSIS
        Fetches the policies of both sides for Compare-InforcerEnvironments.
    .DESCRIPTION
        The destination is collected in a separate runspace while the source is collected here, so
        the two slow policies calls overlap. The runspace imports this module and works on a copy
        of the destination session (token renewed here first); its warnings are re-emitted here.
        If it fails for any reason, the destination is collected here afterwards, as before.
        When baseline IDs are specified, filters each tenant's policies to only those
        belonging to the specified baseline. A baseline the destination only inherits from the source does not
        remove policies there: ScopeIds names the ones in the baseline, see Compare-InforcerPolicySettings.
    .PARAMETER SourceTenantId
        Source tenant identifier. Accepts numeric ID, GUID, or tenant name.
    .PARAMETER DestinationTenantId
        Destination tenant identifier. Accepts numeric ID, GUID, or tenant name.
    .PARAMETER SourceSession
        Inforcer session hashtable for the source tenant. Defaults to $script:InforcerSession.
    .PARAMETER DestinationSession
        Inforcer session hashtable for the destination tenant. Defaults to $script:InforcerSession.
    .PARAMETER IncludingAssignments
        Only warns when a side comes from snapshots, which have no assignments.
    .PARAMETER FetchGraphData
        When specified, connects to Microsoft Graph to resolve group ObjectIDs and assignment
        filter IDs to friendly display names. Requires Microsoft.Graph.Authentication module
        and interactive sign-in for each tenant.
    .PARAMETER SourceBaselineId
        Optional baseline GUID or friendly name. Filters source tenant policies to the baseline.
    .PARAMETER DestinationBaselineId
        Optional baseline GUID or friendly name. Filters destination tenant policies to the baseline.
    .PARAMETER SourceBackupPath
        Backup file of Get-InforcerBaselinePolicies that is the whole source.
    .PARAMETER DestinationBackupPath
        Backup file of Get-InforcerBaselinePolicies that is the whole destination.
    .OUTPUTS
        Hashtable with keys: SourceName, DestinationName, SourceBaselineName, DestinationBaselineName, SourceDocData,
        DestinationDocData and NotRead (per side, Source and Destination: the policy types inforcer could not read).
    #>
    [CmdletBinding()]
    param(
        [Parameter()]
        [object]$SourceTenantId,

        [Parameter()]
        [object]$DestinationTenantId,

        [Parameter()]
        [hashtable]$SourceSession,

        [Parameter()]
        [hashtable]$DestinationSession,

        [Parameter()]
        [switch]$IncludingAssignments,

        [Parameter()]
        [switch]$FetchGraphData,

        [Parameter()]
        [string]$SourceBaselineId,

        [Parameter()]
        [string]$DestinationBaselineId,

        [Parameter()]
        [string]$SourceBackupPath,

        [Parameter()]
        [string]$DestinationBackupPath
    )

    if ($null -eq $SourceSession) { $SourceSession = $script:InforcerSession }
    if ($null -eq $DestinationSession) { $DestinationSession = $script:InforcerSession }

    $originalSession = $script:InforcerSession

    $sourceBaselineName = $null
    $destBaselineName = $null

    # ── How each side is read ──
    # A backup, or a baseline without a tenant, comes from policy snapshots. The other side then does too:
    # live policies order lists differently, and the comparison would report that as differences.
    $srcIsBaseline = [bool]$SourceBackupPath -or -not $SourceTenantId
    $dstIsBaseline = [bool]$DestinationBackupPath -or -not $DestinationTenantId
    $useSnapshots = $srcIsBaseline -or $dstIsBaseline
    $getReader = {
        param($Tenant, $Baseline, $Backup, $Session)
        if ($Backup) { return @{ Command = 'Get-InforcerSnapshotDocData'; Params = @{ BackupPath = $Backup } } }
        if (-not $Tenant) { return @{ Command = 'Get-InforcerSnapshotDocData'; Params = @{ BaselineId = $Baseline } } }
        if ($useSnapshots -and $Session.ApiVersion -eq 'v1') { return @{ Command = 'Get-InforcerSnapshotDocData'; Params = @{ TenantId = $Tenant } } }
        if ($useSnapshots) { Write-Warning "Tenant '$Tenant' is read live because an API key cannot read policy snapshots. Lists in a different order can show up as differences; connect with an API client to avoid this." }
        @{ Command = 'Get-InforcerDocData'; Params = @{ TenantId = $Tenant } }
    }
    $srcReader = & $getReader $SourceTenantId $SourceBaselineId $SourceBackupPath $SourceSession
    $dstReader = & $getReader $DestinationTenantId $DestinationBaselineId $DestinationBackupPath $DestinationSession
    if ($useSnapshots -and $IncludingAssignments) {
        Write-Warning 'Policy snapshots hold no assignments: an empty assignment in this report means unknown, not unassigned.'
    }
    $sourceLabel = if ($SourceBackupPath) { "backup '$SourceBackupPath'" } elseif ($srcIsBaseline) { "baseline '$SourceBaselineId'" } else { "tenant '$SourceTenantId'" }
    $destLabel = if ($DestinationBackupPath) { "backup '$DestinationBackupPath'" } elseif ($dstIsBaseline) { "baseline '$DestinationBaselineId'" } else { "tenant '$DestinationTenantId'" }

    $destPs = $null
    $destAsync = $null
    try {
        # ── Destination, in parallel ──
        if (-not $DestinationBackupPath -and (Get-InforcerAuthHeader -Session $DestinationSession -ErrorAction Ignore)) {
            $sessionCopy = @{}
            foreach ($key in $DestinationSession.Keys) {
                $value = $DestinationSession[$key]
                $sessionCopy[$key] = if ($value -is [securestring]) { $value.Copy() } else { $value }
            }
            $destPs = [PowerShell]::Create()
            $null = $destPs.AddScript({
                param($ManifestPath, $Session, $Command, $Params)
                Import-Module $ManifestPath -ErrorAction Stop
                & (Get-Module InforcerCommunity) {
                    param($s, $c, $p)
                    $script:InforcerSession = $s
                    & $c @p
                } $Session $Command $Params
            }.ToString())
            $null = $destPs.AddParameters(@{
                ManifestPath  = Join-Path $ExecutionContext.SessionState.Module.ModuleBase 'InforcerCommunity.psd1'
                Session       = $sessionCopy
                Command       = $dstReader.Command
                Params        = $dstReader.Params
            })
            $destAsync = $destPs.BeginInvoke()
        }

        # ── Source ──
        Write-Host 'Collecting source tenant data...' -ForegroundColor Gray
        $script:InforcerSession = $SourceSession
        $readerParams = $srcReader.Params
        $sourceDocData = & $srcReader.Command @readerParams
        if ($null -eq $sourceDocData -or $null -eq $sourceDocData.Policies) {
            Write-Error -Message "Failed to collect data for source $sourceLabel. The API may be unavailable — try again later." `
                -ErrorId 'SourceDataCollectionFailed' -Category ConnectionError
            return $null
        }

        # ── Source baseline filtering (while source session is active) ──
        if (-not $srcIsBaseline -and -not [string]::IsNullOrWhiteSpace($SourceBaselineId)) {
            Write-Host "  Filtering source to baseline: $SourceBaselineId" -ForegroundColor Gray
            $sourceBaselineName = Select-InforcerBaselinePolicies -DocData $sourceDocData -BaselineId $SourceBaselineId
            if ($null -eq $sourceBaselineName) {
                Write-Error -Message "Failed to filter source tenant to baseline '$SourceBaselineId'." `
                    -ErrorId 'SourceBaselineFilterFailed' -Category InvalidResult
                return $null
            }
        }

        # ── Destination ──
        Write-Host 'Collecting destination tenant data...' -ForegroundColor Gray
        $script:InforcerSession = $DestinationSession
        $destDocData = $null
        if ($destAsync) {
            try {
                $out = $destPs.EndInvoke($destAsync)
                $last = if ($out.Count -gt 0) { $out[$out.Count - 1] } else { $null }
                # A result whose fetch reported an error is incomplete: fetch it again in the foreground,
                # so the error reaches the caller under its own -ErrorAction.
                if ($last -is [hashtable] -and $destPs.Streams.Error.Count -eq 0) {
                    $destDocData = [hashtable]$last
                    foreach ($w in $destPs.Streams.Warning) { Write-Warning $w.Message }
                }
            } catch {
                Write-Verbose "Parallel destination fetch failed; fetching it now: $($_.Exception.Message)"
            }
        }
        if ($null -eq $destDocData) {
            $readerParams = $dstReader.Params
            $destDocData = & $dstReader.Command @readerParams
        }
        if ($null -eq $destDocData -or $null -eq $destDocData.Policies) {
            Write-Error -Message "Failed to collect data for destination $destLabel. The API may be unavailable — try again later." `
                -ErrorId 'DestDataCollectionFailed' -Category ConnectionError
            return $null
        }

        # ── Destination baseline filtering (while dest session is active) ──
        # The destination inherits the source's baseline when none was given. Scoping one side
        # only compares N baseline policies against the destination's ENTIRE estate, so every
        # destination-only setting scores as a deviation: 3-policy baseline vs 756-policy tenant
        # reported 0.2% where inforcer itself reports 100% for the same pair.
        $sourceBaseline = if ($SourceBackupPath) { $sourceDocData.BaselineId } else { $SourceBaselineId }
        $effectiveDestBaseline = if ($dstIsBaseline) { $null } else { $DestinationBaselineId }
        $baselineInherited = $false
        # A tenant can have a setting of the baseline in any policy. Leaving the other policies out would report it as
        # missing, so an inherited baseline only marks which policies are in it.
        $destFullDocData = $destDocData.Clone()
        if (-not $dstIsBaseline -and [string]::IsNullOrWhiteSpace($effectiveDestBaseline) -and -not [string]::IsNullOrWhiteSpace($sourceBaseline)) {
            $effectiveDestBaseline = $sourceBaseline
            $baselineInherited = $true
        }

        if (-not [string]::IsNullOrWhiteSpace($effectiveDestBaseline)) {
            Write-Host "  Filtering destination to baseline: $effectiveDestBaseline" -ForegroundColor Gray
            # Inherited: a baseline policy that is not in the tenant is no news, its settings are looked up in every policy.
            $quiet = if ($baselineInherited) { @{ WarningAction = 'SilentlyContinue' } } else { @{} }
            $destBaselineName = Select-InforcerBaselinePolicies -DocData $destDocData -BaselineId $effectiveDestBaseline @quiet
            if ($null -eq $destBaselineName) {
                # An explicit -DestinationBaselineId that fails is an error. An inherited one is
                # not: the destination simply may not be a member of the source's baseline, which
                # is a legitimate comparison to want. Select-InforcerBaselinePolicies returns
                # $null before it mutates DocData, so the unfiltered destination is still intact.
                if (-not $baselineInherited) {
                    Write-Error -Message "Failed to filter destination tenant to baseline '$DestinationBaselineId'." `
                        -ErrorId 'DestBaselineFilterFailed' -Category InvalidResult
                    return $null
                }
                Write-Warning ("Destination tenant '$DestinationTenantId' could not be scoped to baseline '$sourceBaseline' " +
                    'so the comparison runs against its full policy set. Every destination-only policy then counts as a ' +
                    'deviation, which understates the alignment score. Pass -DestinationBaselineId to scope it explicitly.')
                $effectiveDestBaseline = $null
            } elseif ($baselineInherited) {
                $destFullDocData.ScopeIds = [System.Collections.Generic.HashSet[string]]::new([string[]]@($destDocData.Policies | ForEach-Object { "$($_.id)" }))
                $destDocData = $destFullDocData
                $destBaselineName = $null   # the whole tenant is searched
            }
        }
    } finally {
        $script:InforcerSession = $originalSession
        if ($destPs) {
            try { if ($destPs.InvocationStateInfo.State -eq 'Running') { $destPs.Stop() } } catch { $null }
            $destPs.Dispose()
        }
    }

    # ── Graph enrichment (resolve group names and assignment filters) ──
    $srcGraphMaps = @{}; $dstGraphMaps = @{}

    if ($FetchGraphData) {
        Write-Host 'Connecting to Microsoft Graph for assignment resolution...' -ForegroundColor Cyan

        # Always sign in separately for each tenant to ensure correct Azure AD context
        $srcTenantName = if ($sourceDocData.Tenant.tenantFriendlyName) { $sourceDocData.Tenant.tenantFriendlyName } else { $SourceTenantId }
        $dstTenantName = if ($destDocData.Tenant.tenantFriendlyName) { $destDocData.Tenant.tenantFriendlyName } else { $DestinationTenantId }

        if ($srcIsBaseline) { Write-Warning 'The source is a baseline, so there is no tenant to sign in to: its IDs keep their raw value.' }
        else {
            Write-Host "  Sign in for SOURCE tenant: $srcTenantName" -ForegroundColor Yellow
            $srcGraphMaps = Resolve-InforcerGraphEnrichment -DocData $sourceDocData -Label "Source ($srcTenantName)" -ConditionalAccess -ComplianceRules
        }

        if ($dstIsBaseline) { Write-Warning 'The destination is a baseline, so there is no tenant to sign in to: its IDs keep their raw value.' }
        else {
            Write-Host "  Sign in for DESTINATION tenant: $dstTenantName" -ForegroundColor Yellow
            $dstGraphMaps = Resolve-InforcerGraphEnrichment -DocData $destDocData -Label "Destination ($dstTenantName)" -ConditionalAccess -ComplianceRules
        }
    }

    # ── Helper: inject compliance rules and link discovery scripts ──
    # Shared by both source and destination pipelines
    $enrichComplianceData = {
        param([object[]]$Policies, [hashtable]$GraphMaps, [string]$Label)

        # Inject rulesContent for policies that DON'T have a linked script
        $linkedPolicyIds = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($p in $Policies) {
            if ($p.policyData -and -not [string]::IsNullOrWhiteSpace($p.policyData.deviceComplianceScriptId)) {
                [void]$linkedPolicyIds.Add($p.policyData.id)
            }
        }
        if ($GraphMaps.ComplianceRulesMap -and $GraphMaps.ComplianceRulesMap.Count -gt 0) {
            $injected = 0
            foreach ($policy in $Policies) {
                if ($null -eq $policy.policyData -or $null -eq $policy.policyData.id) { continue }
                $compliancePolicyId = $policy.policyData.id
                if ($GraphMaps.ComplianceRulesMap.ContainsKey($compliancePolicyId) -and -not $linkedPolicyIds.Contains($compliancePolicyId)) {
                    $policy.policyData | Add-Member -NotePropertyName 'rulesContent' -NotePropertyValue $GraphMaps.ComplianceRulesMap[$compliancePolicyId] -Force
                    $injected++
                }
            }
            if ($injected -gt 0) { Write-Host "  Injected compliance rules into $injected $Label policies" -ForegroundColor Gray }
        }

        # Link compliance discovery scripts to their parent compliance policies
        $scriptById = @{}
        foreach ($p in $Policies) {
            if ($p.policyTypeId -eq 104 -and $p.policyData -and $p.policyData.id) {
                $scriptById[$p.policyData.id] = $p
            }
        }
        if ($scriptById.Count -gt 0) {
            foreach ($policy in $Policies) {
                if ($null -eq $policy.policyData -or $null -eq $policy.policyData.id) { continue }
                if ($policy.policyTypeId -eq 104) { continue }
                $policyId = $policy.policyData.id
                # Priority 1: Graph-based link
                $scriptId = $null
                if ($GraphMaps.ComplianceScriptLinkMap -and $GraphMaps.ComplianceScriptLinkMap.ContainsKey($policyId)) {
                    $scriptId = $GraphMaps.ComplianceScriptLinkMap[$policyId]
                }
                # Priority 2: Inforcer API deviceComplianceScriptId (often empty — API limitation)
                if (-not $scriptId) {
                    $infoScriptId = "$($policy.policyData.deviceComplianceScriptId)"
                    if ($infoScriptId -match '^[0-9a-f]{8}-') { $scriptId = $infoScriptId }
                }
                if (-not $scriptId -or -not $scriptById.ContainsKey($scriptId)) { continue }
                $scriptPolicy = $scriptById[$scriptId]
                $policyName = if ($policy.displayName) { $policy.displayName } else { $policy.name }
                Write-Host "  Linked script ($Label): '$policyName' -> '$($scriptPolicy.displayName)'" -ForegroundColor Green
                $scriptName = @($scriptPolicy.displayName, $scriptPolicy.name, $scriptPolicy.policyData.displayName | Where-Object { $_ })[0]
                $policy.policyData | Add-Member -NotePropertyName 'linkedComplianceScript' -NotePropertyValue "$scriptName" -Force
            }
        }
    }

    & $enrichComplianceData @($sourceDocData.Policies) $srcGraphMaps 'source'
    & $enrichComplianceData @($destDocData.Policies) $dstGraphMaps 'destination'

    $sourceDocData.GraphMaps = $srcGraphMaps; $destDocData.GraphMaps = $dstGraphMaps
    $nameOf = { param($Doc) @($Doc.Tenant.tenantFriendlyName, $Doc.Tenant.tenantDnsName, "Tenant $($Doc.TenantId)" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })[0] }
    @{
        SourceName              = & $nameOf $sourceDocData
        DestinationName         = & $nameOf $destDocData
        SourceBaselineName      = $sourceBaselineName
        DestinationBaselineName = $destBaselineName
        SourceDocData           = $sourceDocData
        DestinationDocData      = $destDocData
        # A type inforcer could not read on one side is not missing there.
        NotRead                 = @{ Source = @($sourceDocData.FailedPolicyTypes | Where-Object { $_ }); Destination = @($destDocData.FailedPolicyTypes | Where-Object { $_ }) }
    }
}
