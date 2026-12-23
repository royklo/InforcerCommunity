function ConvertFrom-InforcerPolicySnapshot {
    <#
    .SYNOPSIS
        Gives a policy snapshot the property names of a tenant policy (Get-InforcerTenantPolicies) (Private helper).
    .DESCRIPTION
        policyId becomes id, policy becomes policyData, policyTypeName becomes inforcerPolicyTypeName. The rest
        keeps its name. policyId is not unique in a baseline (Teams policies called Global share one), so the
        snapshot's own id is kept as snapshotId. Snapshots have no policyTypeId.
    #>
    [CmdletBinding()]
    [OutputType([PSObject])]
    param([Parameter(Mandatory, ValueFromPipeline)][PSObject]$Snapshot)

    process {
        [PSCustomObject]@{
            id = $Snapshot.policyId; snapshotId = $Snapshot.id; msTenantId = $Snapshot.msTenantId
            displayName = $Snapshot.name; friendlyName = $Snapshot.friendlyName; inforcerPolicyTypeName = $Snapshot.policyTypeName
            product = $Snapshot.product; primaryGroup = $Snapshot.primaryGroup; secondaryGroup = $Snapshot.secondaryGroup
            platform = $Snapshot.platform; operatingSystem = $Snapshot.operatingSystem
            lastChangedTimestamp = $Snapshot.lastChangedTimestamp; lastVerifiedTimestamp = $Snapshot.lastVerifiedTimestamp
            tags = $Snapshot.tags; baselineTags = $Snapshot.baselineTags; baselines = $Snapshot.baselines
            policyData = $Snapshot.policy
        }
    }
}
