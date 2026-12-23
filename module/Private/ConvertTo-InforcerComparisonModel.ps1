function ConvertTo-InforcerComparisonModel {
    <#
    .SYNOPSIS
        The comparison as a hashtable for scripts: what Compare-InforcerEnvironments returns without -OutputPath (Private helper).
    .PARAMETER Page
        Model from ConvertTo-InforcerComparisonPage.
    .PARAMETER Data
        Result of Get-InforcerComparisonData, for the names of both sides.
    .PARAMETER Assignments
        The same GraphMaps per side as for the page: adds who each policy is assigned to.
    .PARAMETER Comparison
        Result of Compare-InforcerPolicySettings -IncludeDetail; needed for the assignments.
    .PARAMETER Notes
        What was left out, in the sentences the page shows.
    .PARAMETER Complete
        False when a policy or policy type could not be read.
    .OUTPUTS
        Hashtable: Complete, Notes, AlignmentScore, TotalItems, Counters, Products (Counters and Categories with ComparisonRows) and ManualReview.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param([Parameter(Mandatory)]$Page, [Parameter(Mandatory)][hashtable]$Data, [hashtable]$Assignments, $Comparison, [AllowEmptyCollection()][string[]]$Notes = @(), [bool]$Complete = $true)

    $status = @{ s = 'Matched'; ch = 'Conflicting'; o = 'SourceOnly'; n = 'DestOnly' }
    $zero = { @{ Matched = 0; Conflicting = 0; SourceOnly = 0; DestOnly = 0 } }
    $products = [ordered]@{}; $counters = & $zero; $review = [ordered]@{}
    $who = @{ Old = @{}; New = @{} }
    if ($Assignments) {
        foreach ($side in 'Old', 'New') {
            if ($null -eq $Assignments[$side]) { continue }
            foreach ($p in $Comparison.detail["$($side.ToLowerInvariant())Policies"]) { $who[$side]["$($p.inforcerPolicyTypeName)`0$(Get-InforcerFactPolicyName $p)"] = (Get-InforcerPolicyAssignmentText $p $Assignments[$side]) -join '; ' }
        }
    }
    foreach ($r in $Page.records) {
        if (-not $r.Counted -or -not $r.State) { continue }
        $product, $primary, $secondary = $r.Place; $category = Get-InforcerCategoryKey -PrimaryGroup $primary -SecondaryGroup $secondary; if (-not $category) { $category = 'General' }
        $name = Get-InforcerSettingLabel $r
        if ($r.State -eq 'c') {
            if (-not $review['Not in the data']) { $review['Not in the data'] = [System.Collections.Generic.List[object]]::new() }
            $review['Not in the data'].Add(@{ PolicyName = $r.OldPolicies -join '; '; Side = 'Source'; ProfileType = $r.Type; Settings = @(@{ Name = $name; Value = '' }) }); continue
        }
        if (-not $products.Contains($product)) { $products[$product] = @{ Counters = & $zero; Categories = [ordered]@{} } }
        if (-not $products[$product].Categories.Contains($category)) { $products[$product].Categories[$category] = @{ ComparisonRows = [System.Collections.Generic.List[object]]::new() } }
        $counters[$status[$r.State]]++; $products[$product].Counters[$status[$r.State]]++
        $value = { param($Values) if (@($Values).Count) { @(Format-InforcerSettingValue -Record $r -Values $Values) -join '; ' } else { '' } }
        $row = @{
            Name = $name; SettingPath = $r.Id; LookupKey = $r.Id; HasDefinitionId = $r.Type -eq 'Intune Configuration Policies'; Category = "$product / $category"; Status = $status[$r.State]
            SourcePolicy = $r.OldPolicies -join '; '; SourceValue = & $value $r.Old; DestPolicy = $r.NewPolicies -join '; '; DestValue = & $value $r.New
            IsDeprecated = "$($r.Name) $($r.Old) $($r.New)" -match 'deprecated'
        }
        if ($Assignments) {
            $row.SourceAssignment = @($r.OldPolicies | ForEach-Object { $who.Old["$($r.Type)`0$_"] } | Where-Object { $_ } | Select-Object -Unique) -join '; '
            $row.DestAssignment = @($r.NewPolicies | ForEach-Object { $who.New["$($r.Type)`0$_"] } | Where-Object { $_ } | Select-Object -Unique) -join '; '
        }
        $products[$product].Categories[$category].ComparisonRows.Add($row)
    }
    foreach ($t in $Page.twice) {
        $key = 'Duplicate Settings (Different Values)'; if (-not $review[$key]) { $review[$key] = [System.Collections.Generic.List[object]]::new() }
        foreach ($side in @{ N = 'Source'; V = $t.o }, @{ N = 'Destination'; V = $t.w }) {
            if (@($side.V).Count -lt 2) { continue }
            foreach ($v in $side.V) { foreach ($policy in $v[1]) { $review[$key].Add(@{ PolicyName = $policy; Side = $side.N; ProfileType = $t.c; Settings = @(@{ Name = $t.n; Value = $v[0] -join '; ' }) }) } }
        }
    }
    @{
        SourceName = $Data.SourceName; DestinationName = $Data.DestinationName; SourceBaselineName = $Data.SourceBaselineName; DestinationBaselineName = $Data.DestinationBaselineName
        GeneratedAt = [datetime]::UtcNow; Complete = $Complete; Notes = $Notes; AlignmentScore = $Page.score; TotalItems = $counters.Matched + $counters.Conflicting + $counters.SourceOnly + $counters.DestOnly
        Counters = $counters; Products = $products; ManualReview = $review; IncludingAssignments = [bool]$Assignments
    }
}
