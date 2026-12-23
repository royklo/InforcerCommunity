# The model behind the comparison page: products, policy types, groups and rows. Property names are short because the
# model is embedded in the page. Row: n name, c context, o source lines, w destination lines, st state (ch different,
# o only in the source, n only in the destination, c not in the data, s same), k settings, t technical, d description key,
# f the scripts or profiles behind the lines, per side, as keys of 'text', q per side the policies of each value,
# h where Intune shows the setting. Rows that are the same are in the model too; the reader chooses whether to see them.

$script:InforcerProductTitles = @{ 'Entra' = 'Entra ID'; 'Exchange' = 'Exchange Online'; 'M365 Admin Center' = 'Microsoft 365 admin center' }
$script:InforcerProductOrder = 'Entra', 'Intune', 'Defender', 'Exchange', 'SharePoint', 'Teams', 'Purview', 'M365 Admin Center'

function Sort-InforcerByKey {
    # Stable sort on ordinal text, so the order is the same on every culture and platform.
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseApprovedVerbs', '')]
    param([object[]]$Items, [scriptblock]$Key)
    if (-not $Items.Count) { return }
    $keys = [string[]]::new($Items.Count)
    for ($i = 0; $i -lt $Items.Count; $i++) { $keys[$i] = "$($Items[$i] | ForEach-Object $Key)`0$($i.ToString('D7'))" }
    $sorted = [object[]]$Items.Clone(); [array]::Sort([array]$keys, [array]$sorted, [System.Collections.IComparer][System.StringComparer]::Ordinal)   # the casts matter: the generic overload sorts a copy
    $sorted
}

function Get-InforcerPolicyTypeTitle {
    # inforcer's product and groups as one title: 'Windows: Settings Catalog'.
    param([string]$Product, [string]$Primary, [string]$Secondary)
    $a = if ($Primary -in 'All', 'Settings') { '' } else { $Primary }; $b = if ($Secondary -eq 'All') { '' } else { $Secondary }
    if ($a -and $b -in 'Policies', 'Settings', 'Rules') { return "$a $($b.ToLowerInvariant())" }
    if (-not $a -and -not $b) { return $(switch ($Product) { 'M365 Admin Center' { 'Admin center settings' } 'Purview' { 'Audit settings' } default { "$Product settings" } }) }
    if (-not $a -or $b.StartsWith($a, [System.StringComparison]::OrdinalIgnoreCase) -or $a -in 'Exchange', 'Information Protection', 'Meetings', 'Events', 'External Access', 'Mail Flow', 'Organization', 'Insider Risk', 'Conditional Access', 'Tenant Administration', 'Self-Service Trials and Purchases') {
        return $(switch ($b) { 'Products' { 'Self-service trials and purchases' } 'IRM Settings' { 'Insider risk settings' } 'Organization Config' { 'Organization settings' } default { $b } })
    }
    "$($a): $b"
}

function Get-InforcerSettingTopic {
    # The heading a setting goes under when a page is sorted by setting.
    param($Record)
    if ($Record.Type -eq 'Device Compliance Policy') { return 'Compliance rules' }
    if ($Record.Type -ne 'Intune Configuration Policies') { return 'Profiles uploaded as a file' }
    $path = Get-InforcerCategoryPath $Record.Id
    if (-not $path.Count) { return 'Not in the Intune catalog' }
    if ($path -contains 'Microsoft Defender Antivirus') { return 'Defender' }
    if ($path.Count -gt 1 -and $path[0] -in 'Windows Components', 'System', 'Network', 'Control Panel', 'Start Menu and Taskbar', 'MSS (Legacy)') { return $path[1] }
    if ($path[0].StartsWith('Microsoft Edge')) { return 'Microsoft Edge' }
    if ($path[0] -eq 'Google') { return 'Google Chrome' }
    if ($path[0] -cmatch '^Microsoft (Access|Excel|Office|Outlook|PowerPoint|Project|Publisher|Visio|Word|OneNote)') { return 'Microsoft Office' }
    $path[0]
}

function Split-InforcerLongLabel {
    # Some catalog labels are a whole explanation: the short answer first, the explanation after `u{1}.
    param([string]$Text)
    if (-not $script:InforcerLongLabel.Contains($Text)) { return $Text }
    if ($Text -cmatch '(?s)^\((Enabled?|Disabled?)\) (.+)$') { return "$(if ($Matches[1][0] -eq 'E') { 'Enabled' } else { 'Disabled' })`u{1}$($Matches[2])" }
    if ($Text -cmatch '^If you (enable|set this setting to 1|configure this setting to enabled)\b') { return "Enabled`u{1}$Text" }
    if ($Text -cmatch '^If you (either )?(disable|set this setting to 0|configure this setting to disabled)\b') { return "Disabled`u{1}$Text" }
    if ($Text -cmatch '(?s)^(.{3,75}?)(?:\. |: | - )(\S.+)$') { return "$($Matches[1])`u{1}$($Matches[2])" }
    $Text
}

function Get-InforcerContentLabel {
    # What a script or profile is and how long: its text is shown below the row.
    param([string]$Name, [string]$Text)
    $kind = if ($Name -match '(?i)payload$') { 'Profile' } elseif ($Name -match '(?i)rulesContent$') { 'Rules' } elseif ($Text -match '^\s*#!.*python') { 'Python script' } elseif ($Text -match '^\s*#!') { 'Shell script' } else { 'PowerShell script' }
    $count = [regex]::Split($Text.TrimEnd(), '\r\n|\r|\n').Count
    "$kind, $($count.ToString('N0', [cultureinfo]::InvariantCulture)) $(if ($count -eq 1) { 'line' } else { 'lines' })"
}

function ConvertTo-InforcerComparisonRow {
    <#
    .SYNOPSIS
        Turns records into rows: settings that say one thing together become one row (Private helper).
    .PARAMETER Items
        Hashtables with Record, State and Index.
    .PARAMETER SourceLabel
        How a sentence names the source.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Items, [string]$SourceLabel = 'the source')
    $rows = [System.Collections.Generic.List[object]]::new(); $used = [System.Collections.Generic.HashSet[int]]::new()
    $all = @(foreach ($item in $Items) {
            $r = $item.Record; $catalog = $r.Type -eq 'Intune Configuration Policies'; $path = @(if ($catalog) { "$((Get-InforcerCatalogEntry $r.Id).CategoryName)" -split ' > ' })
            $label = if ($r.Type -eq 'Conditional Access Policy' -and $script:InforcerConditionalAccessNames.ContainsKey($r.Name)) { $script:InforcerConditionalAccessNames[$r.Name] } else { Get-InforcerSettingLabel $r }
            @{ Index = $item.Index; Record = $r; State = $item.State; Name = $label; Catalog = $catalog; Category = "$(if ($path) { $path[-1] })"; Children = [System.Collections.Generic.List[object]]::new()
                Old = $(if ($null -ne $r.Old) { , [object[]]@(Format-InforcerSettingValue -Record $r -Values $r.Old) }); New = $(if ($null -ne $r.New) { , [object[]]@(Format-InforcerSettingValue -Record $r -Values $r.New) }) }
        })
    $bare = { param($n) ($n -creplace '\s*\((User|Device)\)$', '').Trim().TrimEnd(':').ToLowerInvariant() }
    $childLines = {   # lines of a setting under another one
        param($ParentName, $x, $Side)
        $lines = @($x[$Side]); if (-not $lines.Count -or $null -eq $x[$Side]) { return }
        if ((& $bare $x.Name) -ceq (& $bare $ParentName)) { return $lines }
        "$(($x.Name -creplace ':?\s*(\((User|Device)\))?$', '').Trim()): $($lines -join ', ')"
    }
    $emit = {
        param($Name, $Context, $Parts, $Old, $New, $Category)
        $rows.Add([ordered]@{ n = $Name; c = $Context; o = $Old; w = $New; st = $Parts[0].State; k = @($Parts).Count
                t = [object[]]@(foreach ($p in $Parts) { , @($p.Record.Id, [object[]]@($p.Record.OldPolicies), [object[]]@($p.Record.NewPolicies), $p.Record.Type) }); category = $Category; form = (@($Parts.Record.Form | Where-Object { $_ } | Select-Object -Unique) -join '. ') })
        $files = foreach ($side in 'Old', 'New') { , [object[]]@($Parts[0].Record.$side | Where-Object { "$_" -cmatch '^sha256:\w+ \(' }) }
        if ($files[0].Count -or $files[1].Count) { $rows[-1].f = $files }
        # Several values on one side: say which policy has which value.
        if (@($Parts).Count -eq 1) {
            $r = $Parts[0].Record; $per = foreach ($side in @{ B = $r.OldBy; L = $Old }, @{ B = $r.NewBy; L = $New }) { , [object[]]@(if ($side.B.Count -gt 1 -and $side.B.Count -eq @($side.L).Count) { $side.B }) }
            if ($per[0].Count -or $per[1].Count) { $rows[-1].q = $per }
        }
    }

    # ── Conditional Access ──
    if ($all.Count -and $all[0].Record.Type -eq 'Conditional Access Policy') {
        foreach ($state in 'o', 'n') {
            $byId = [ordered]@{}; foreach ($x in $all) { if ($x.State -ceq $state) { $byId[$x.Record.Id] = $x } }
            $side = if ($state -ceq 'o') { 'Old' } else { 'New' }
            $text = { param($Id) if ($byId.Contains($Id)) { "$(@($byId[$Id][$side])[0])" } }
            $raw = { param($Id) if ($byId.Contains($Id)) { "$(@($byId[$Id].Record.$side)[0])" } }
            foreach ($set in @(
                    @{ P = 'sessionControls.signInFrequency.'; N = { 'Sign in again' }; C = { '' }; V = { if ((& $raw "$($p)isEnabled") -eq 'false') { return 'Off' }; $(if ((& $raw "$($p)frequencyInterval") -ceq 'everyTime') { 'Every time' } else { "Every $(& $text "$($p)value") $("$(& $text "$($p)type")".ToLowerInvariant())" }) + $(if ((& $raw "$($p)authenticationType") -ceq 'primaryAndSecondaryAuthentication') { ', with password and MFA' }) } }
                    @{ P = 'sessionControls.persistentBrowser.'; N = { 'Browser remembers the sign-in' }; C = { '' }; V = { if ((& $raw "$($p)isEnabled") -eq 'false') { 'Off' } else { & $text "$($p)mode" } } }
                    @{ P = 'conditions.devices.deviceFilter.'; N = { if ((& $text "$($p)mode") -eq 'Exclude') { 'Devices left out' } else { 'Only these devices' } }; C = { '' }; V = { & $text "$($p)rule" } }
                    @{ P = 'grantControls.authenticationStrength.'; N = { 'Accepted MFA methods' }; C = { "List: $(& $text "$($p)displayName")" }; V = { $byId["$($p)allowedCombinations"][$side] } })) {
                $p = $set.P; $parts = @($byId.Keys | Where-Object { $_.StartsWith($p, [System.StringComparison]::Ordinal) } | ForEach-Object { $byId[$_] }); if (-not $parts.Count -or ($p -eq 'grantControls.authenticationStrength.' -and -not $byId.Contains("$($p)allowedCombinations"))) { continue }
                foreach ($x in $parts) { [void]$used.Add($x.Index) }
                $value = [object[]]@(& $set.V); $none = [object[]]@()
                if ($state -ceq 'o') { & $emit (& $set.N) (& $set.C) $parts $value $none '' } else { & $emit (& $set.N) (& $set.C) $parts $none $value '' }
            }
        }
    }

    # ── Settings Catalog: items of one group, and settings that belong to another setting ──
    $containers = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::Ordinal)
    foreach ($x in $all) {
        if ($used.Contains($x.Index) -or -not $x.Catalog -or $x.Record.Id -notmatch '^(.*\[[^\]]*\])/') { continue }
        $key = "$($Matches[1])`0$($x.State)"; if (-not $containers.Contains($key)) { $containers.Add($key, [System.Collections.Generic.List[object]]::new()) }; $containers[$key].Add($x)
    }
    foreach ($key in @($containers.Keys)) {
        $parts = $containers[$key]; if ($parts.Count -lt 2) { continue }
        foreach ($x in $parts) { [void]$used.Add($x.Index) }
        $container = $key.Split("`0")[0]; $root = (($container -replace '\[.*$', '') -split '/')[-1].ToLowerInvariant(); $itemName = [regex]::Match($container, '\[([^\]]*)\]$').Groups[1].Value
        $title = "$(if ($script:InforcerSettingsCatalog) { $script:InforcerSettingsCatalog[$root].DisplayName })"; if (-not $title) { $title = $parts[0].Category }
        & $emit $title $(if ($itemName.StartsWith('sha')) { '' } else { $itemName }) $parts ([object[]]@(foreach ($x in $parts) { & $childLines '' $x 'Old' })) ([object[]]@(foreach ($x in $parts) { & $childLines '' $x 'New' })) ''
    }
    $live = @($all | Where-Object { -not $used.Contains($_.Index) })
    $catalogById = [System.Collections.Generic.Dictionary[string, object]]::new([System.StringComparer]::Ordinal)
    foreach ($x in $live) { if ($x.Catalog) { $catalogById["$($x.State)`0$($x.Record.Id)"] = $x } }
    foreach ($x in $live) {
        if (-not $x.Catalog) { continue }
        # The nearest parent is the longest other ID this one starts with.
        for ($at = $x.Record.Id.LastIndexOf('_'); $at -gt 0; $at = $x.Record.Id.LastIndexOf('_', $at - 1)) {
            $parent = $null
            if ($catalogById.TryGetValue("$($x.State)`0$($x.Record.Id.Substring(0, $at))", [ref]$parent)) { $parent.Children.Add($x); [void]$used.Add($x.Index); break }
        }
    }
    $tree = { param($x) $x; foreach ($child in @($x.Children | Sort-Object { $_.Index })) { & $tree $child } }
    foreach ($x in $live) {
        if ($used.Contains($x.Index)) { continue }
        $parts = @(& $tree $x)
        $sides = foreach ($side in 'Old', 'New') { if ($null -eq $x[$side]) { , $null } else { , [object[]]@($x[$side]; foreach ($child in @($parts | Select-Object -Skip 1)) { & $childLines $x.Name $child $side }) } }
        & $emit $x.Name '' $parts $sides[0] $sides[1] $x.Category
    }

    # ── Rows with the same name need a context that tells them apart ──
    $count = @{}; foreach ($row in $rows) { $count[$row.n] = 1 + $count[$row.n] }
    foreach ($row in $rows) {
        if ($row.category -and -not $row.c -and ($count[$row.n] -gt 1 -or @($row.n -split '\s+' | Where-Object { $_ }).Count -le 2) -and -not $row.n.Contains($row.category, [System.StringComparison]::OrdinalIgnoreCase)) { $row.c = $row.category }
        $row.Remove('category')
    }
    $twins = {
        $groups = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::Ordinal)
        foreach ($row in $rows) { $key = "$($row.n.ToLowerInvariant())`0$($row.c)"; if (-not $groups.Contains($key)) { $groups.Add($key, [System.Collections.Generic.List[object]]::new()) }; $groups[$key].Add($row) }
        foreach ($group in $groups.Values) { if ($group.Count -gt 1) { , $group } }
    }
    foreach ($group in @(& $twins)) {
        $policies = @($group | ForEach-Object { @($_.t[0][1]) -join "`0" } | Select-Object -Unique)
        foreach ($row in $group) {
            if ($policies.Count -eq $group.Count) { $row.c = "Policy in $($SourceLabel): $(@($row.t[0][1]) -join ', ')"; continue }
            $path = (Get-InforcerCategoryPath (($row.t[0][0] -split '\]/')[-1])) -join ' > '; if ($path) { $row.c = $path }
        }
    }
    foreach ($group in @(& $twins)) {
        foreach ($row in $group) {
            $id = ($row.t[0][0] -split '\]/')[-1]; $words = $id.ToLowerInvariant().Split('_'); $parent = ''
            for ($i = $words.Count - 1; $i -gt 1 -and $script:InforcerSettingsCatalog; $i--) { $name = $script:InforcerSettingsCatalog[($words[0..($i - 1)] -join '_')].DisplayName; if ($name -and $name -cne $row.n) { $parent = $name; break } }
            $tail = if ($parent -and -not $parent.Contains('(Deprecated)')) { $parent } else { ($id -creplace '.*(~|_config_|com\.apple\.)', '').Replace('_', ' ').Replace('~', ' ') }
            $row.c = "$(if ($row.c) { "$($row.c): " })$tail"
        }
    }
    $number = @{}; $notes = @{}
    foreach ($x in $all) { if ($x.Record.Note) { $notes[$x.Record.Id] = $x.Record.Note } }
    foreach ($row in $rows) {
        if ($row.c.Contains('sha256')) { $row.c = $row.c -replace '[: ]*[^:>]*\[sha256:\w+\]$', ''; $key = "$($row.n)`0$($row.c)"; $number[$key]++; $row.n += " ($($number[$key]))" }
        if ($notes.ContainsKey($row.t[0][0])) { $row.c = $notes[$row.t[0][0]]; $row.n = $row.n -creplace ' \((User|Device)\)$', '' }
        if ($row.form) { $row.c = "$(if ($row.c) { "$($row.c). " })$($row.form)" }; $row.Remove('form')
        foreach ($side in 'o', 'w') { if ($row[$side].Count) { $row[$side] = [object[]]@($row[$side] | ForEach-Object { Split-InforcerLongLabel $_ }) } }
    }
    $rank = @{ ch = 0; c = 1; o = 2; n = 3; s = 4 }
    Sort-InforcerByKey $rows.ToArray() { "$($rank[$_.st])$($_.n.ToLowerInvariant())" }
}

function Get-InforcerPolicyAssignmentText {
    # Who a policy is assigned to, one line each. Nothing at all when this kind of policy has no assignments.
    param($Policy, $Maps)
    $data = $Policy.policyData; $known = $false; $raw = $null
    foreach ($source in @{ O = $data; N = 'assignments' }, @{ O = $Policy; N = 'assignments' }, @{ O = $data; N = 'inforcerAssignments' }, @{ O = $Policy; N = 'inforcerAssignments' }) {
        if ($null -eq $source.O -or -not $source.O.PSObject.Properties[$source.N]) { continue }
        $known = $true; $raw = $source.O.($source.N)
        if ($raw -is [string]) { $raw = if ($raw.TrimStart().StartsWith('[')) { $raw | ConvertFrom-Json -Depth 100 } }
        if (@($raw | Where-Object { $_ }).Count) { break }
    }
    if (-not $known) { return }
    $names = @{}; if ($Maps.GroupNameMap) { $names.GroupNameMap = $Maps.GroupNameMap }; if ($Maps.FilterMap) { $names.FilterMap = $Maps.FilterMap }
    $lines = @(foreach ($a in @(Resolve-InforcerAssignments -RawAssignments $raw @names)) { $text = Format-InforcerAssignmentString -Assignments $a; if ($text) { $text -replace '^([0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12})', 'Group with ID $1' -replace '^Exclude: ', 'Left out: ' } })
    , [object[]]@($lines | Sort-Object -Unique)
}

function Get-InforcerPlaceCrumb {
    # Where a policy type sits: 'Intune > macOS > Configuration Profiles'.
    param([string[]]$Place)
    $product, $rest = $Place; $title = $script:InforcerProductTitles[$product]
    @($(if ($title) { $title } else { $product }); $rest) | Where-Object { $_ } | Join-String -Separator ' > '
}

function Get-InforcerAttentionRow {
    <#
    .SYNOPSIS
        Settings that need a look whatever the other side does: set more than once with another value, or deprecated (Private helper).
    .OUTPUTS
        Hashtable: twice and old. A row: n name, c context, o and w a list of [lines, policies],
        at the crumb of the policy type it belongs to.
    #>
    param($Comparison, $Records, $Titles, $Crumbs)
    # Per policy: macOS and iOS share setting IDs.
    $places = @{}; foreach ($r in $Records) { if ($r.Place) { foreach ($policy in @($r.OldPolicies) + @($r.NewPolicies)) { $places["$($r.Type)`0$($r.Id)`0$policy"] = Get-InforcerPlaceCrumb $r.Place } } }
    $at = { param($r, $policy) $place = $places["$($r.Type)`0$($r.Id)`0$policy"]; if ($place) { $place } else { $Crumbs["$($r.Type)`0$policy"] } }
    $label = { param($r) Get-InforcerSettingLabel $r }
    $context = { param($r, $policy) $category = "$((Get-InforcerCatalogEntry $r.Id).CategoryName)" -replace '^.* > ', ''; (@($Titles["$($r.Type)`0$policy"], $category) | Where-Object { $_ }) -join ': ' }
    $sides = foreach ($facts in $Comparison.detail.oldFacts, $Comparison.detail.newFacts) {
        $byKey = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::Ordinal)
        foreach ($f in $facts) { if (-not $f.Merged -or $f.Reason -or $f.Path -eq 'scheduledActionsForRule') { continue }; if (-not $byKey.Contains($f.Key)) { $byKey.Add($f.Key, [System.Collections.Generic.List[object]]::new()) }; $byKey[$f.Key].Add($f) }
        , $byKey
    }
    $cells = {
        param($Facts)
        , [object[]]@(foreach ($g in @(Group-InforcerFactByValue $Facts)) {
                $f = $g[0]; $value = if ($f.Long) { $f.Long } else { "$($f.Value)" }
                if ($f.Choice) { $text = (Resolve-InforcerSettingName -SettingDefinitionId $f.Id -ChoiceValue $value).ValueLabel; if ($text) { $value = $text } }
                $lines = if ($f.Content) { @(Get-InforcerContentLabel $f.Path $f.Content) } else { @(Format-InforcerSettingValue -Record @{ Type = $f.Type; Name = $f.Path; Id = $f.Path } -Values $value) }
                , @([object[]]$lines, [object[]]@($g.Policy | Select-Object -Unique))
            })
    }
    $twice = foreach ($key in @(@($sides[0].Keys) + @($sides[1].Keys) | Select-Object -Unique)) {
        $hit = @(foreach ($side in $sides) { $facts = @($side[$key] | Where-Object { $_ }); if ($facts.Count -gt 1 -and @($facts.PolicyIndex | Select-Object -Unique).Count -gt 1 -and @(Group-InforcerFactByValue $facts).Count -gt 1) { $facts[0] } })
        if (-not $hit.Count) { continue }
        $r = @{ Type = $hit[0].Type; Id = $hit[0].Path; Name = $(if ($hit[0].Id) { (Resolve-InforcerSettingName -SettingDefinitionId $hit[0].Id).DisplayName } else { $hit[0].Path }) }
        [ordered]@{ n = & $label $r; at = & $at $r $hit[0].Policy; c = & $context $r $hit[0].Policy; o = & $cells $sides[0][$key]; w = & $cells $sides[1][$key] }
    }
    $old = foreach ($r in $Records) {
        if ($null -eq $r.Old -or "$($r.Name) $($r.Old) $($r.New)" -notmatch 'deprecated') { continue }
        $cell = { param($Values, $Policies) , [object[]]@(if (@($Values).Count) { , @([object[]]@(Format-InforcerSettingValue -Record $r -Values $Values), [object[]]$Policies) }) }
        [ordered]@{ n = & $label $r; at = Get-InforcerPlaceCrumb $r.Place; c = & $context $r @(@($r.OldPolicies) + @($r.NewPolicies))[0]; o = & $cell $r.Old $r.OldPolicies; w = & $cell $r.New $r.NewPolicies }
    }
    @{ twice = [object[]]@(Sort-InforcerByKey @($twice | Where-Object { $_ }) { "$($_.c) $($_.n)".ToLowerInvariant() }); old = [object[]]@(Sort-InforcerByKey @($old | Where-Object { $_ }) { "$($_.c) $($_.n)".ToLowerInvariant() }) }
}

function ConvertTo-InforcerComparisonPage {
    <#
    .SYNOPSIS
        Builds the model of the comparison page: every difference once, under its product and policy type (Private helper).
    .DESCRIPTION
        Settings of Settings Catalog and compliance policies are grouped by topic, whichever policy holds them;
        Conditional Access is grouped by what the policies do. Everything follows from fixed rules.
        Throws when a difference would be left out.
    .PARAMETER Comparison
        Result of Compare-InforcerPolicySettings -IncludeDetail.
    .PARAMETER SourceLabel
        How a sentence names the source, such as 'the current baseline'.
    .PARAMETER DestinationLabel
        How a sentence names the destination.
    .PARAMETER Assignments
        GraphMaps per side (Old, New) to also show who the policies are assigned to; a side that is $null has no
        assignments in its data.
    .OUTPUTS
        Ordered dictionary: t (policy types), none (types without a difference), desc (Microsoft's descriptions),
        text (scripts and profiles in full), twice (set more than once), old (deprecated), as (assignments), score,
        counts, hidden (properties that differ but configure nothing), rest (types without a difference, with what is the
        same), and records for ConvertTo-InforcerComparisonModel.
    #>
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param([Parameter(Mandatory)]$Comparison, [string]$SourceLabel = 'the source', [string]$DestinationLabel = 'the destination', [hashtable]$Assignments)
    Initialize-InforcerOptionLabel
    $records = @(Get-InforcerComparisonRecord -Comparison $Comparison -SourceLabel $SourceLabel -DestinationLabel $DestinationLabel)
    $joinKey = { param($a, $b) "$a`0$b" }
    $area = @{ Old = @{}; New = @{} }
    foreach ($side in 'Old', 'New') { foreach ($p in $Comparison.detail["$($side.ToLowerInvariant())Policies"]) { $area[$side][(& $joinKey $p.inforcerPolicyTypeName (Get-InforcerFactPolicyName $p))] = @("$($p.product)", "$($p.primaryGroup)", "$($p.secondaryGroup)") } }
    $partner = @{}; $covered = @{}
    foreach ($m in $Comparison.policyMap) {
        $key = & $joinKey $m.type $m.oldPolicy
        if ($m.newPolicies.Count) { $covered[$key] = $true; if ($null -ne $m.similarity) { $partner[$key] = $m.newPolicies[0].policy } }
    }
    $sources = @{}
    foreach ($r in $records) { foreach ($n in $r.NewPolicies) { $key = & $joinKey $r.Type $n; if (-not $sources.ContainsKey($key)) { $sources[$key] = [System.Collections.Generic.HashSet[string]]::new() }; foreach ($o in $r.OldPolicies) { [void]$sources[$key].Add($o) } } }

    # ── Every record goes to one policy type ──
    $defender = 'Defender', 'Microsoft Defender Antivirus', 'Windows Defender Security Center', 'Microsoft Defender for Endpoint'
    $types = [ordered]@{}; $expected = 0; $hidden = 0
    for ($i = 0; $i -lt $records.Count; $i++) {
        $r = $records[$i]; if (-not $r.Counted) { continue }
        $side = 'New'; $policy = $r.NewPolicies[0]
        if (-not $r.NewPolicies.Count) {
            $side = 'Old'; $policy = $r.OldPolicies[0]; $key = & $joinKey $r.Type $policy
            $other = if ($partner[$key]) { $partner[$key] } elseif ($area.New.ContainsKey($key) -and $r.Type -ne 'Teams Meeting Policies') { $policy }
            if ($other) { $side = 'New'; $policy = $other }
        }
        $place = $area[$side][(& $joinKey $r.Type $policy)]
        # Defender settings stay together, whichever Intune policy holds them.
        if ($r.Type -eq 'Intune Configuration Policies' -and ($place -join '|') -eq 'Intune|Windows|Settings Catalog' -and @((Get-InforcerCategoryPath $r.Id) | Where-Object { $_ -in $defender }).Count) {
            $place = if ($r.Id -match 'attacksurface') { @('Defender', 'Windows', 'Attack Surface Reduction') } else { @('Defender', 'All', 'Antivirus') }
        }
        $typeKey = $place -join "`0"; $r.Place = $place
        if (-not $types.Contains($typeKey)) { $types[$typeKey] = @{ Place = $place; Items = [System.Collections.Generic.List[object]]::new(); Groups = [ordered]@{}; SameBy = [ordered]@{}; Policies = [ordered]@{}; Same = 0; Real = 0; Unknown = $false } }
        $t = $types[$typeKey]; $groupKey = "$side`0$(& $joinKey $r.Type $policy)"; $t.Policies[$groupKey] = $policy
        if ($r.Kind -ne 'real') { if ($r.Why -in '', 'policy', 'general', 'form', 'scope') { $r.State = 's'; 
                $item = @{ Record = $r; State = 's'; Index = $i }; $t.Items.Add($item); $t.Same++
                if (-not $t.SameBy.Contains($groupKey)) { $t.SameBy[$groupKey] = @{ Side = $side; Type = $r.Type; Policy = $policy; Items = [System.Collections.Generic.List[object]]::new() } }; $t.SameBy[$groupKey].Items.Add($item)
            } else { $hidden++ }
            continue
        }
        $state = if ($null -eq $r.Old) { 'c' } elseif (-not $r.Old.Count) { 'n' } elseif (-not $r.New.Count) { 'o' } else { 'ch' }; $r.State = $state
        $item = @{ Record = $r; State = $state; Index = $i }; $t.Items.Add($item); $t.Real++; $expected++; if ($state -eq 'c' -and $r.Type -eq 'Conditional Access Policy') { $t.Unknown = $true }
        if (-not $t.Groups.Contains($groupKey)) { $t.Groups[$groupKey] = @{ Side = $side; Type = $r.Type; Policy = $policy; Items = [System.Collections.Generic.List[object]]::new() } }
        $t.Groups[$groupKey].Items.Add($item)
    }

    # ── Policy types in a fixed order, the most differences first ──
    $platforms = @{ 'Conditional Access' = 0; 'Windows' = 1; 'macOS' = 2; 'iOS/iPadOS' = 3; 'Android' = 4 }
    # Policies that hold one tenant setting each go in one table: a table per policy is a page of headings.
    $oneTable = @($script:InforcerEntryPolicyTypes) + 'Password Protection', 'Group Settings', 'Password Expiration Policy', 'Certificate-based authentication', 'Exchange Organization Config', 'Mail Flow Settings', 'Exchange ExternalInOutlook', 'Self Service Policy', 'Intune Settings'
    $page = [System.Collections.Generic.List[object]]::new(); $none = [System.Collections.Generic.List[object]]::new(); $rest = [System.Collections.Generic.List[object]]::new(); $shown = 0
    $sorted = Sort-InforcerByKey @($types.Values) { $at = $script:InforcerProductOrder.IndexOf($_.Place[0]); $platform = $platforms[$_.Place[1]]; '{0:D2}{1}{2:D7}' -f $(if ($at -lt 0) { 99 } else { $at }), $(if ($null -eq $platform) { 5 } else { $platform }), (9999999 - $_.Real) }
    foreach ($t in $sorted) {
        $product, $primary, $secondary = $t.Place; $productTitle = if ($script:InforcerProductTitles[$product]) { $script:InforcerProductTitles[$product] } else { $product }; $title = Get-InforcerPolicyTypeTitle $product $primary $secondary
        if (-not $t.Real) { $none.Add(@($productTitle, $title)); if (-not $t.Same) { continue } }
        $groups = [System.Collections.Generic.List[object]]::new()
        if (@($t.Items | Where-Object { $_.Record.Type -in 'Intune Configuration Policies', 'Device Compliance Policy' }).Count) {
            $topics = [ordered]@{}
            foreach ($item in $t.Items) { $topic = Get-InforcerSettingTopic $item.Record; if (-not $topics.Contains($topic)) { $topics[$topic] = [System.Collections.Generic.List[object]]::new() }; $topics[$topic].Add($item) }
            $from = @{}
            if ($topics.Count -gt 5) {   # a heading for one or two rows is noise
                $small = @($topics.Keys | Where-Object { @(ConvertTo-InforcerComparisonRow -Items @($topics[$_] | Where-Object { $_.State -cne 's' }) -SourceLabel $SourceLabel).Count -lt 4 })
                foreach ($topic in $small) {
                    $items = $topics[$topic]; $topics.Remove($topic); if (-not $topics.Contains('Other settings')) { $topics['Other settings'] = [System.Collections.Generic.List[object]]::new() }
                    foreach ($item in $items) { $topics['Other settings'].Add($item); $from[$item.Record.Id] = $topic }
                }
            }
            foreach ($topic in $topics.Keys) {
                $rows = @(ConvertTo-InforcerComparisonRow -Items $topics[$topic].ToArray() -SourceLabel $SourceLabel)
                if ($topic -ceq 'Other settings') { foreach ($row in $rows) { $origin = $from[$row.t[0][0]]; if ($origin -and -not $row.c.Contains($origin, [System.StringComparison]::OrdinalIgnoreCase)) { $row.c = "$origin$(if ($row.c) { ": $($row.c)" })" } } }
                $groups.Add([ordered]@{ kind = 'set'; part = 0; new = $topic; old = [object[]]@(''); rows = [object[]]$rows })
            }
            $ordered = @(Sort-InforcerByKey $groups.ToArray() { "$([int]($_.new -ceq 'Other settings'))$($_.new.ToLowerInvariant())" })
        } else {
            $sameRows = { param($Key) if ($t.SameBy.Contains($Key)) { ConvertTo-InforcerComparisonRow -Items $t.SameBy[$Key].Items.ToArray() -SourceLabel $SourceLabel } }
            foreach ($g in $t.Groups.Values) {
                $key = & $joinKey $g.Type $g.Policy
                $old = if ($g.Side -eq 'New') { Sort-InforcerByKey @(@($sources[$key]) + @($g.Items | ForEach-Object { $_.Record.OldPolicies }) | Where-Object { $_ } | Select-Object -Unique) { $_ } } else { @($g.Policy) }
                $kind = if (-not @($g.Items | Where-Object { $_.State -cne 'c' }).Count) { 'u' } elseif ($g.Side -eq 'Old') { 'o' } elseif (@($old).Count) { 'ch' } else { 'n' }
                $groups.Add([ordered]@{ kind = $kind; part = [int]($kind -ceq 'o' -and $covered.ContainsKey($key)); new = $(if ($g.Side -eq 'New') { $g.Policy } else { '' }); old = [object[]]@($old); rows = [object[]]@(@(ConvertTo-InforcerComparisonRow -Items $g.Items.ToArray() -SourceLabel $SourceLabel) + @(& $sameRows "$($g.Side)`0$key")) })
            }
            foreach ($key in $t.SameBy.Keys) { if (-not $t.Groups.Contains($key)) { $g = $t.SameBy[$key]; $groups.Add([ordered]@{ kind = 's'; part = 0; new = $g.Policy; old = [object[]]@(Sort-InforcerByKey @($g.Items | ForEach-Object { $_.Record.OldPolicies } | Select-Object -Unique) { $_ }); rows = [object[]]@(& $sameRows $key) }) } }
            $kinds = @{ ch = 0; o = 1; n = 2; u = 3; s = 4 }; $ordered = @(Sort-InforcerByKey $groups.ToArray() { "$($kinds[$_.kind])$("$(if ($_.new) { $_.new } else { $_.old[0] })".ToLowerInvariant())" })
        }
        $rows = @($ordered | ForEach-Object { $_.rows }); foreach ($row in $rows) { if ($row.st -cne 's') { $shown += $row.k } }
        $entry = [ordered]@{ p = $productTitle; name = $title; crumb = Get-InforcerPlaceCrumb $t.Place; one = -not @($t.Items | Where-Object { $_.Record.Type -notin $oneTable }).Count; s = $t.Real
            c = [object[]]@(foreach ($state in 'ch', 'o', 'n', 'c') { @($rows | Where-Object { $_.st -ceq $state }).Count }); same = $t.Same; unknown = $t.Unknown; g = [object[]]$ordered
            quiet = [object[]]@(Sort-InforcerByKey @($t.Policies.Keys | Where-Object { -not $t.Groups.Contains($_) } | ForEach-Object { $t.Policies[$_] } | Select-Object -Unique) { $_ }) }
        if ($primary -eq 'Conditional Access' -and $secondary -eq 'Policies') { $entry.topics = [object[]]@(Get-InforcerConditionalAccessTopic -OldFacts $Comparison.detail.oldFacts -NewFacts $Comparison.detail.newFacts) }
        if ($t.Real) { $page.Add($entry) } else { $rest.Add($entry) }
    }
    if ($shown -ne $expected) { throw "The comparison page would show $shown of $expected differences." }

    $descriptions = [ordered]@{}; $texts = [ordered]@{}; $contents = @{}
    foreach ($f in @($Comparison.detail.oldFacts) + @($Comparison.detail.newFacts)) { if ($f.Content) { $contents["$($f.Value)"] = $f.Content } }
    foreach ($t in @($page) + @($rest)) { foreach ($g in $t.g) { foreach ($row in $g.rows) {
                $where = (Get-InforcerCategoryPath (($row.t[0][0] -split '\]/')[-1])) -join ' > '; if ($where) { $row.h = $where }
                if ($row.Contains('f')) {
                    $keys = foreach ($i in 0, 1) {
                        $side = ('o', 'w')[$i]; $lines = [object[]]@($row[$side])
                        , [object[]]@(for ($j = 0; $j -lt $row.f[$i].Count; $j++) {
                                $value = $row.f[$i][$j]; if (-not $contents.ContainsKey($value)) { continue }
                                $key = $value.Substring(7, 16); $texts[$key] = $contents[$value]; $key
                                if ($lines.Count -eq $row.f[$i].Count) { $lines[$j] = Get-InforcerContentLabel $row.t[0][0] $contents[$value] }
                            })
                        if ($null -ne $row[$side]) { $row[$side] = $lines }
                    }
                    if ($keys[0].Count -or $keys[1].Count) { $row.f = $keys } else { $row.Remove('f') }
                }
                $id = (($row.t[0][0] -split '\]/')[-1] -replace '\[[^\]]*\]$', '').ToLowerInvariant(); $text = "$(if ($script:InforcerSettingsCatalog) { $script:InforcerSettingsCatalog[$id].Description })"
                if ($text.Length -gt 25) { $descriptions[$id] = ($text -replace '\s*\n\s*', "`n").Trim(); $row.d = $id }
            } } }
    # ── Beside the differences: settings that need a look, and who the policies are for ──
    $titles = @{}; $crumbs = @{}; foreach ($side in 'Old', 'New') { foreach ($e in $area[$side].GetEnumerator()) { $crumbs[$e.Key] = Get-InforcerPlaceCrumb $e.Value; $titles[$e.Key] = Get-InforcerPolicyTypeTitle $e.Value[0] $e.Value[1] $e.Value[2] } }
    $attention = Get-InforcerAttentionRow -Comparison $Comparison -Records @($records | Where-Object { $_.Counted -and $_.State }) -Titles $titles -Crumbs $crumbs
    # Each goes under its policy type. One whose type has nothing else to show still has to be somewhere.
    $entries = @($page) + @($rest)
    foreach ($row in @($attention.twice) + @($attention.old)) { if ($entries.Count -and $row.at -notin $entries.crumb) { $row.at = @(@($entries | Where-Object { $_.crumb.StartsWith("$("$($row.at)".Split(' > ')[0]) > ") }) + $entries)[0].crumb } }
    $who = $null
    if ($Assignments) {
        $read = { param($Policy, $Maps) if ($null -ne $Maps) { Get-InforcerPolicyAssignmentText $Policy $Maps } }
        $noId = { param($Lines) ($Lines -replace '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}', 'ID' | Sort-Object) -join "`0" }
        $newLeft = [System.Collections.Generic.List[object]]@($Comparison.detail.newPolicies)
        $who = foreach ($p in $Comparison.detail.oldPolicies) {
            $name = Get-InforcerFactPolicyName $p; $key = & $joinKey $p.inforcerPolicyTypeName $name
            $other = @($newLeft | Where-Object { $_.inforcerPolicyTypeName -eq $p.inforcerPolicyTypeName -and (Get-InforcerFactPolicyName $_) -eq $(if ($partner[$key]) { $partner[$key] } else { $name }) })[0]
            $o = & $read $p $Assignments.Old; $w = $null; if ($other) { [void]$newLeft.Remove($other); $w = & $read $other $Assignments.New }
            if ($null -eq $o -and $null -eq $w) { continue }
            $otherName = if ($other) { Get-InforcerFactPolicyName $other } else { '' }
            [ordered]@{ n = $name; ty = "$($p.inforcerPolicyTypeName)"; c = $titles[$key]; m = $(if ($otherName -cne $name) { $otherName } else { '' }); o = $o; w = $w; st = $(if (-not $other) { 'o' } elseif ($null -eq $o -or $null -eq $w) { 'c' } elseif (($o -join "`0") -ceq ($w -join "`0")) { 's' } elseif ((& $noId $o) -ceq (& $noId $w)) { 'u' } else { 'ch' }) }   # u: only IDs differ, which says nothing without names
        }
        $who = @($who) + @(foreach ($p in $newLeft) { $w = & $read $p $Assignments.New; if ($null -ne $w) { $name = Get-InforcerFactPolicyName $p; [ordered]@{ n = $name; ty = "$($p.inforcerPolicyTypeName)"; c = $titles[(& $joinKey $p.inforcerPolicyTypeName $name)]; m = ''; o = $null; w = $w; st = 'n' } } })
        $rank = @{ ch = 0; u = 1; o = 2; n = 3; c = 4; s = 5 }; $who = [object[]]@(Sort-InforcerByKey @($who | Where-Object { $_ }) { "$($rank[$_.st])$($_.c) $($_.n)".ToLowerInvariant() })
    }
    $counts = @{ s = 0; ch = 0; o = 0; n = 0; c = 0 }; foreach ($r in $records) { if ($r.Counted -and $r.State) { $counts[$r.State]++ } }
    $total = $counts.s + $counts.ch + $counts.o + $counts.n
    # Nothing compared is not the same as fully aligned: no score.
    [ordered]@{ score = $(if ($total) { [math]::Round($counts.s / $total * 100, 1) }); counts = $counts; hidden = $hidden; rest = $rest.ToArray(); twice = $attention.twice; old = $attention.old; as = $who; records = $records; t = $page.ToArray(); none = $none.ToArray(); desc = $descriptions; text = $texts }
}
