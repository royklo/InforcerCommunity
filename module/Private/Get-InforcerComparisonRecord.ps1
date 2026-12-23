# One record per compared setting, from the detail of Compare-InforcerPolicySettings. Kind says what the reader should
# do with it: 'real' is a difference, 'same' is equal, 'cosmetic' differs only in form (Why says how).

# Properties that describe or administer a policy but configure nothing.
$script:InforcerDescriptiveProperties = [System.Collections.Generic.HashSet[string]]::new([string[]](
        'id', 'description', 'policyType', 'templateId', 'fileName', 'payloadName', 'payloadFileName', 'supportsScopeTags', 'isValid', 'comment', 'publisher', 'deviceHealthScriptType', 'isGlobalScript',
        'objectClass', 'exchangeVersion', 'organizationId', 'organizationalUnitRoot', 'distributionSyncStatus', 'expectedLocations', 'failedLocations', 'guid', 'exchangeObjectId', 'immutableId', 'identity', 'distinguishedName',
        'createdBy', 'lastModifiedBy', 'objectVersion', 'parentPolicyName', 'policyRulesMetaData', 'policyCategory', 'maximumBlobRuleLength', 'ruleVersion', 'size', 'isRuleConfigurationSupported', 'endOfSupportDate',
        'deployableContentDisplayName', 'whenChanged', 'whenChangedUTC', 'whenCreated', 'whenCreatedUTC', 'readOnly', 'privacyInformationUrl'), [System.StringComparer]::Ordinal)

# The same Windows setting in Settings Catalog and in an update ring.
$script:InforcerEquivalentSettings = @(
    @{ Catalog = 'device_vendor_msft_policy_config_update_deferfeatureupdatesperiodindays'; Property = 'featureUpdatesDeferralPeriodInDays' }
    @{ Catalog = 'device_vendor_msft_policy_config_update_deferqualityupdatesperiodindays'; Property = 'qualityUpdatesDeferralPeriodInDays' }
)

function Get-InforcerComparisonRecord {
    <#
    .SYNOPSIS
        Turns the setting-by-setting comparison into one record per setting (Private helper).
    .PARAMETER Comparison
        Result of Compare-InforcerPolicySettings -IncludeDetail.
    .PARAMETER SourceLabel
        How a sentence names the source, such as 'the current baseline'.
    .PARAMETER DestinationLabel
        How a sentence names the destination.
    .OUTPUTS
        PSCustomObject: Ref, Type, Name, Id, Old, New, OldPolicies, NewPolicies, Kind, Why, Note, Counted.
        Form says that both sides have the same in another form, such as another order.
        OldBy and NewBy name the policies per value when a side has several values. Place and State are filled in by
        ConvertTo-InforcerComparisonPage.
        Old and New are lists of values; both are $null when the setting is not in the data.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([Parameter(Mandatory)]$Comparison, [string]$SourceLabel = 'the source', [string]$DestinationLabel = 'the destination')

    $records = [System.Collections.Generic.List[object]]::new()
    $add = {
        param($Ref, $From, $Name, $Id, $Old, $New, $OldPolicies, $NewPolicies, $Kind, $Why)
        $records.Add([pscustomobject]@{ Ref = $Ref; Type = "$($From.type)"; Name = "$Name"; Id = "$Id"; Old = $Old; New = $New; OldPolicies = @($OldPolicies); NewPolicies = @($NewPolicies); OldBy = @(); NewBy = @(); Kind = $Kind; Why = $Why; Note = ''; Form = ''; Counted = $true; Place = $null; State = '' })
    }
    $texts = { param($Entries) , [object[]]@($Entries | Where-Object { $_ } | ForEach-Object { if ($_.label) { "$($_.label)" } else { "$($_.value)" } }) }
    $names = { param($Entries) , [object[]]@($Entries | Where-Object { $_ } | ForEach-Object { $_.policies } | Select-Object -Unique) }
    $by = { param($Entries) , [object[]]@(if (@($Entries).Count -gt 1) { $Entries | ForEach-Object { @($_.policies) -join ', ' } }) }
    $detail = $Comparison.detail

    foreach ($x in $detail.same) {
        $o = & $names $x.old; $n = & $names $x.new
        $equal = [System.Collections.Generic.HashSet[string]]::new([string[]]$o, [System.StringComparer]::Ordinal).SetEquals([string[]]$n)
        & $add '' $x $x.setting $(if ($x.id) { $x.id } else { $x.setting }) (& $texts $x.old) (& $texts $x.new) $o $n $(if ($equal) { 'same' } else { 'cosmetic' }) $(if ($equal) { '' } else { 'policy' })
        $records[-1].OldBy = & $by $x.old; $records[-1].NewBy = & $by $x.new
    }
    foreach ($x in @($Comparison.different) + @($Comparison.onlyInOld)) {
        $new = & $texts $x.new
        if ($x.Contains('removedItems')) { $new = [object[]]@($detail.fullNew[$x.ref]) }
        $form = "$($x.note)".StartsWith('Same ')
        & $add $x.ref $x $x.setting $(if ($x.id) { $x.id } else { $x.setting }) (& $texts $x.old) $new (& $names $x.old) (& $names $x.new) $(if ($form) { 'cosmetic' } else { 'real' }) $(if ($form) { 'form' } else { '' })
        if ($form -or $x.note -like '*another order') { $records[-1].Form = $x.note }
        $records[-1].OldBy = & $by $x.old; $records[-1].NewBy = & $by $x.new
    }
    # A tenant can have extra Teams meeting policies: those are compared with the general one.
    $meeting = @{}
    foreach ($f in $detail.newFacts) { if ($f.Type -eq 'Teams Meeting Policies' -and -not $f.Reason) { if (-not $meeting.ContainsKey($f.Path)) { $meeting[$f.Path] = [ordered]@{} }; $meeting[$f.Path]["$($f.Value)"] = $f.Policy } }
    foreach ($x in $Comparison.withoutCounterpart) {
        foreach ($setting in $x.settings.GetEnumerator()) {
            $value = "$($setting.Value)"; $general = if ($x.type -eq 'Teams Meeting Policies') { $meeting[$setting.Key] }
            $equal = $general -and [System.Collections.Generic.HashSet[string]]::new([string[]]@($general.Keys)).Contains($value)
            & $add $x.ref $x $setting.Key $setting.Key ([object[]]@($value)) ([object[]]@(if ($equal) { $value } elseif ($general) { $general.Keys })) @($x.policy) @(if ($general) { $general.Values | Select-Object -Unique }) $(if ($equal) { 'cosmetic' } else { 'real' }) $(if ($equal) { 'general' } else { '' })
        }
    }
    foreach ($x in $Comparison.notComparable) { & $add 'U' $x $x.setting $x.setting $null $null @(if ($x.side -ne 'new') { $x.policies }) @(if ($x.side -eq 'new') { $x.policies }) 'real' '' }

    $addedByKey = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::Ordinal)
    foreach ($f in $detail.added) {
        if ($addedByKey.Contains($f.Key)) { $entry = $addedByKey[$f.Key]; if ($entry.Policies -cnotcontains $f.Policy) { $entry.Policies.Add($f.Policy) }; if (-not $entry.Values.Contains("$($f.Value)")) { $entry.Values.Add("$($f.Value)") }; $entry.By["$($f.Value)"] = @(@($entry.By["$($f.Value)"]) + $f.Policy | Where-Object { $_ } | Select-Object -Unique); continue }
        $entry = @{ Fact = $f; Policies = [System.Collections.Generic.List[string]]@("$($f.Policy)"); Values = [System.Collections.Generic.List[string]]@("$($f.Value)"); By = [System.Collections.Hashtable]::new([System.StringComparer]::Ordinal) }; $entry.By["$($f.Value)"] = @($f.Policy); $addedByKey.Add($f.Key, $entry)
    }
    foreach ($entry in $addedByKey.Values) {
        $f = $entry.Fact; $resolved = if ($f.Id) { Resolve-InforcerSettingName -SettingDefinitionId $f.Id -ChoiceValue "$($f.Value)" }
        $values = if ($entry.Values.Count -gt 1) { @($entry.Values | ForEach-Object { $label = if ($f.Choice) { (Resolve-InforcerSettingName -SettingDefinitionId $f.Id -ChoiceValue $_).ValueLabel }; if ($label) { $label } else { $_ } }) } elseif ($f.Choice -and $resolved.ValueLabel) { @($resolved.ValueLabel) } else { @("$($f.Value)") }
        & $add 'N' @{ product = $f.Product; type = $f.Type } $(if ($resolved.DisplayName) { $resolved.DisplayName } else { $f.Path }) $f.Path ([object[]]@()) ([object[]]$values) @() $entry.Policies 'real' ''
        if ($entry.Values.Count -gt 1) { $records[-1].NewBy = @($entry.Values | ForEach-Object { @($entry.By[$_]) -join ', ' }) }
    }

    # ── What differs but configures nothing ──
    foreach ($r in $records) {
        if ($r.Kind -ne 'real' -or $null -eq $r.Old -or $r.Ref -clike 'D*') { continue }
        $leaf = ($r.Id -split '\.| / ')[-1]; $values = @(@($r.Old) + @($r.New) | ForEach-Object { "$_".Trim().ToLowerInvariant() })
        $purview = $r.Type.StartsWith('Purview') -and $r.Type -ne 'Purview Insider Risk Settings'
        $describes = $r.Type -ne 'Intune Configuration Policies' -and ($script:InforcerDescriptiveProperties.Contains($leaf) -or ($purview -and $leaf -cin 'policy', 'type') -or
            ($r.Type -eq 'Purview Sensitivity Label' -and $r.Id -cin 'settings.displayname', 'settings.contenttype', 'settings.isparent', 'settings.tooltip'))   # stored twice in the same label
        if ($describes) { $r.Kind = 'cosmetic'; $r.Why = 'describes' }
        elseif (-not @($values | Where-Object { -not ($_ -in 'notconfigured', 'userdefined', 'notset', '', '[]' -or ($r.Name.StartsWith('requiredAndroidSafetyNet') -and $_ -eq 'none') -or
                        ($_ -eq 'false' -and $leaf -cnotin 'disabled', 'StopRuleProcessing' -and $r.Type -in 'Mail Flow Rules', 'Purview data loss prevention policy')) }).Count) { $r.Kind = 'cosmetic'; $r.Why = 'unset' }
    }

    # ── The same setting under another technical name: compare it, do not list it twice ──
    $join = {
        param($Left, $Right, $Text)
        $Right.Old = $Left.Old; $Right.OldPolicies = $Left.OldPolicies; $Right.OldBy = $Left.OldBy; $Right.Note = $Text; $Left.Counted = $false
        if ([string]::Equals(@($Left.Old) -join "`0", @($Right.New) -join "`0", [System.StringComparison]::OrdinalIgnoreCase)) { $Right.Kind = 'cosmetic'; $Right.Why = 'scope' } else { $Right.Kind = 'real'; $Right.Why = '' }
    }
    $scope = { param($r) if ($r.Id -match 'user_vendor') { 'user' } else { 'device' } }
    $twins = [ordered]@{}
    foreach ($r in $records) {
        if ($r.Type -ne 'Intune Configuration Policies') { continue }
        $key = ($r.Id.ToLowerInvariant() -replace '(user|device)_vendor', 'X_vendor') -replace '_[12]$', ''   # ADMX numbers the user variant 1 and the device variant 2
        if (-not $twins.Contains($key)) { $twins[$key] = [System.Collections.Generic.List[object]]::new() }; $twins[$key].Add($r)
    }
    foreach ($pair in $twins.Values) {
        if ($pair.Count -ne 2 -or (& $scope $pair[0]) -eq (& $scope $pair[1])) { continue }
        $both = @($pair | Where-Object { $_.Old.Count -and $_.New.Count }); $left = @($pair | Where-Object { $_.Old.Count -and -not $_.New.Count }); $right = @($pair | Where-Object { $_.New.Count -and -not $_.Old.Count })
        if ($left.Count -and $right.Count) { & $join $left[0] $right[0] "Set for the $(& $scope $left[0]) in $SourceLabel and for the $(& $scope $right[0]) in $DestinationLabel" }
        elseif ($both.Count -and ($left.Count -or $right.Count)) {
            $extra = @($left + $right)[0]; $side = if ($left.Count) { 'Old' } else { 'New' }
            if ([string]::Equals(@($both[0].$side) -join "`0", @($extra.$side) -join "`0")) { $extra.Counted = $false; $label = if ($left.Count) { $SourceLabel } else { $DestinationLabel }; $both[0].Note = "$($label.Substring(0, 1).ToUpperInvariant())$($label.Substring(1)) sets this for the $(& $scope $extra) as well" }
        }
    }
    foreach ($same in $script:InforcerEquivalentSettings) {
        foreach ($direction in 0, 1) {
            $l, $r = if ($direction) { $same.Property, $same.Catalog } else { $same.Catalog, $same.Property }
            $left = $records.Where({ $_.Id -eq $l -and $_.Old.Count -and -not $_.New.Count -and $_.Counted }, 'First', 1); $right = $records.Where({ $_.Id -eq $r -and $_.New.Count -and -not $_.Old.Count -and $_.Counted }, 'First', 1)
            $where = 'Settings Catalog', 'update ring'; if ($direction) { [array]::Reverse($where) }
            if ($left.Count -and $right.Count) { & $join $left[0] $right[0] "$($where[0]) in $SourceLabel, $($where[1]) in $DestinationLabel" }
        }
    }
    # The comparison works with a hash of a long list; the reader gets the list.
    $long = @{}; foreach ($f in @($detail.oldFacts) + @($detail.newFacts)) { if ($f.Long) { $long["$($f.Value)"] = $f.Long } }
    if ($long.Count) { foreach ($r in $records) { foreach ($side in 'Old', 'New') { for ($i = 0; $i -lt @($r.$side).Count; $i++) { if ($long.ContainsKey("$(@($r.$side)[$i])")) { $r.$side[$i] = $long["$($r.$side[$i])"] } } } } }
    $records
}
