function Get-InforcerSnapshotDocData {
    <#
    .SYNOPSIS
        Collects a baseline, a saved baseline backup or a tenant from policy snapshots, in the shape of Get-InforcerDocData (Private helper).
    .DESCRIPTION
        Shared baselines can only be read this way: /tenants/{id}/policies refuses the tenant that owns them.
        Snapshots and live policies order lists differently, which a comparison reports as differences, so
        both sides of a comparison come from here as soon as one of them does. No assignments: snapshots have none.
    .OUTPUTS
        Hashtable: Tenant, Baselines, Policies, TenantId, CollectedAt (as Get-InforcerDocData),
        BaselineId, BaselineName, OldestSnapshot and NewestSnapshot.
    #>
    [CmdletBinding(DefaultParameterSetName = 'Tenant')]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Tenant')][object]$TenantId,
        [Parameter(Mandatory, ParameterSetName = 'Baseline')][string]$BaselineId,
        [Parameter(Mandatory, ParameterSetName = 'Backup')][string]$BackupPath
    )

    $tenant = $null; $baselines = @(); $id = $null; $name = $null; $collectedAt = [datetime]::UtcNow
    if ($PSCmdlet.ParameterSetName -eq 'Backup') {
        try { $backup = Get-Content -LiteralPath $BackupPath -Raw -ErrorAction Stop | ConvertFrom-Json -Depth 100 -ErrorAction Stop } catch {
            Write-Error -Message "Could not read baseline backup '$BackupPath': $($_.Exception.Message)" -ErrorId 'BackupNotReadable' -Category ReadError
            return
        }
        if ($backup.format -ne 'InforcerBaselineBackup' -or $backup.schemaVersion -ne 1) {
            Write-Error -Message "'$BackupPath' is not a baseline backup this module version can read. Save one with Get-InforcerBaselinePolicies -OutputPath." -ErrorId 'BackupNotSupported' -Category InvalidData
            return
        }
        $policies = @($backup.policies)
        if (-not $policies.Count -or $policies.Count -ne $backup.policyCount) {
            Write-Error -Message "Baseline backup '$BackupPath' is incomplete: it holds $($policies.Count) of $($backup.policyCount) policies." -ErrorId 'BackupIncomplete' -Category InvalidData
            return
        }
        if (@($backup.withoutSettings).Count) { Write-Warning "The backup has no settings for: $(@($backup.withoutSettings) -join '; '). They are not compared." }
        $id = $backup.baseline.id; $name = $backup.baseline.name; $collectedAt = ([datetime]$backup.savedAt).ToUniversalTime()
    } elseif ($PSCmdlet.ParameterSetName -eq 'Baseline') {
        $json = Get-InforcerBaselinePolicies -BaselineId $BaselineId -OutputType JsonObject   # as JSON the names are inforcer's own, as in a tenant or backup
        if (-not $json) { return }
        $policies = @($json | ConvertFrom-Json -Depth 100)
        $baseline = $policies[0].baselines | Where-Object { $_.id -eq $BaselineId.Trim() -or $_.name -eq $BaselineId.Trim() } | Select-Object -First 1
        $id = $baseline.id; $name = $baseline.name
    } else {
        $policies = @(Get-InforcerPolicySnapshot -TenantId $TenantId -IncludePolicyData | ConvertFrom-InforcerPolicySnapshot)
        if (-not $policies.Count) { return }
        $id = $policies[0].msTenantId
        $tenant = Get-InforcerTenant -TenantId $id | Select-Object -First 1
        $baselines = @(Get-InforcerBaselineList)
    }
    if ($name) { $tenant = [PSCustomObject]@{ tenantFriendlyName = $name } }

    foreach ($p in $policies) {
        # The doc model needs a policyTypeId for two types: 10 selects the Settings Catalog parser (without it
        # different policies compare as equal), 104 links compliance scripts to their policy.
        $typeId = if (@($p.policyData.settings | Where-Object { $_.settingInstance }).Count) { 10 }
                  elseif ($p.inforcerPolicyTypeName -eq 'Device Compliance Script') { 104 }
        $p | Add-Member -NotePropertyName policyTypeId -NotePropertyValue $typeId -Force
    }
    $verified = @($policies.lastVerifiedTimestamp | Where-Object { $_ } | ForEach-Object { [datetimeoffset]$_ } | Sort-Object)
    @{
        Tenant = $tenant; Baselines = $baselines; Policies = $policies; TenantId = $id; CollectedAt = $collectedAt
        BaselineId = $(if ($name) { $id }); BaselineName = $name
        OldestSnapshot = $(if ($verified.Count) { $verified[0].UtcDateTime }); NewestSnapshot = $(if ($verified.Count) { $verified[-1].UtcDateTime })
    }
}
