# Setting-by-setting comparison of two sets of policies on the raw data, for every product.
#
# Names of policies differ between tenants and baselines, one policy maps to several, and a wrong "same" is worse
# than a false difference. So this compares raw IDs and values, and uses friendly names for display only.

# Types whose policies together set one configuration: compared per property, whichever policy holds it.
# Every other type is a set of separate objects (Conditional Access policies, scripts, apps), paired on content.
$script:InforcerMergedPolicyTypes = @(
    'Azure AD', 'SharePoint', 'Organisation', 'Exchange Organization Config', 'Mail Flow Settings', 'Self Service Policy',
    'Password Protection', 'Group Settings', 'Exchange ExternalInOutlook', 'Exchange Unified Audit Logging', 'Intune Settings',
    'Intune Settings V2', 'Defender For Endpoint Settings', 'Password Expiration Policy', 'System Preferred Authentication',
    'Certificate-based authentication', 'Teams Tenant Federation Configuration', 'Purview Insider Risk Settings',
    'Device Compliance Policy', 'Device Configuration Policy'
)

# inforcer's own entries for one tenant setting each. Their name is a code word (SmsAuthConfig); friendlyName has the words.
$script:InforcerEntryPolicyTypes = 'Azure AD', 'SharePoint', 'Organisation', 'Intune Settings V2', 'System Preferred Authentication', 'Defender For Endpoint Settings'

function Get-InforcerCanonicalValue {
    # One string per value. Object keys are sorted, and lists too: snapshots return them in no fixed order.
    param($Value, [switch]$SkipId, [switch]$Nested, [switch]$HashScript)
    if ($null -eq $Value) { return 'null' }
    if ($Value -is [bool]) { return "$Value".ToLowerInvariant() }
    if ($Value -is [datetime]) { return $Value.ToUniversalTime().ToString('o') }
    if ($Value -is [string]) {
        if (-not $Nested -or $Value -notmatch '[\[\]{},;\\]') { return $Value }
        # Inside a list, text that looks like the end of an item or a list gets a backslash. ConvertFrom-InforcerCanonicalValue removes it.
        return [regex]::Replace($Value, '(\\*)([\[\]{}]|[,;](?= ))', '$1$1\$2') -replace '(\\+)$', '$1$1'
    }
    if ($Value -is [ValueType]) { return [System.Convert]::ToString($Value, [cultureinfo]::InvariantCulture) }
    if ($Value -is [System.Collections.IEnumerable]) { return '[' + (@($Value | ForEach-Object { Get-InforcerCanonicalValue $_ -SkipId:$SkipId -HashScript:$HashScript -Nested } | Sort-Object -CaseSensitive) -join ', ') + ']' }
    '{' + (@($Value.PSObject.Properties | Where-Object { $_.Name -notmatch '@odata\.(context|count)' -and -not ($SkipId -and $_.Name -eq 'id') } | Sort-Object Name | ForEach-Object { 
                $text = Get-InforcerCanonicalValue $_.Value -SkipId:$SkipId -HashScript:$HashScript -Nested
                "$($_.Name)=$(if ($HashScript -and $_.Value -is [string] -and $_.Name -match '(?i)scriptContent|rulesContent') { "$(Get-InforcerContentHash $text) ($($text.Length) characters)" } else { $text })" }) -join '; ') + '}'
}

function Get-InforcerCatalogFact {
    # The settings in one Settings Catalog settingInstance. $Scope is the repeating item (a firewall rule) it sits in.
    param($Instance, [string]$Scope)
    $id = $Instance.settingDefinitionId
    $path = "$Scope$id"
    switch -Wildcard ($Instance.'@odata.type') {
        '*ChoiceSettingInstance' {
            @{ Path = $path; Id = $id; Value = "$($Instance.choiceSettingValue.value)"; Choice = $true }
            foreach ($child in @($Instance.choiceSettingValue.children)) { if ($child) { Get-InforcerCatalogFact $child $Scope } }
            break
        }
        '*SimpleSettingInstance' {
            if ($Instance.simpleSettingValue.'@odata.type' -like '*SecretSettingValue') { @{ Path = $path; Id = $id; Reason = 'Secret value: the data does not contain it' } }
            else { @{ Path = $path; Id = $id; Value = Get-InforcerCanonicalValue $Instance.simpleSettingValue.value } }
            break
        }
        '*SimpleSettingCollectionInstance' {
            # The order is kept: it matters for some settings, such as cipher suites.
            @{ Path = $path; Id = $id; Value = '[' + (@($Instance.simpleSettingCollectionValue | ForEach-Object { Get-InforcerCanonicalValue $_.value -Nested }) -join ', ') + ']'; Items = @($Instance.simpleSettingCollectionValue.value) }
            break
        }
        '*ChoiceSettingCollectionInstance' {
            @{ Path = $path; Id = $id; Value = '[' + (@($Instance.choiceSettingCollectionValue.value | Sort-Object) -join ', ') + ']' }
            foreach ($item in @($Instance.choiceSettingCollectionValue)) { foreach ($child in @($item.children)) { if ($child) { Get-InforcerCatalogFact $child "$path[$($item.value)]/" } } }
            break
        }
        '*GroupSettingCollectionInstance' {
            $items = @($Instance.groupSettingCollectionValue | Where-Object { $_ })
            $names = @(foreach ($item in $items) { "$(@($item.children | Where-Object { $_.settingDefinitionId -match '_(name|displayname|identifier|bundleidentifier|key)$' -and $_.simpleSettingValue.value })[0].simpleSettingValue.value)" })
            $uses = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase); foreach ($name in $names) { $uses[$name]++ }
            for ($i = 0; $i -lt $items.Count; $i++) {
                $item = $items[$i]; $name = $names[$i]
                if ($name -and $uses[$name] -eq 1) { foreach ($child in @($item.children)) { Get-InforcerCatalogFact $child "$path[$name]/" } }
                elseif ($items.Count -eq 1) {
                    # Single: the same item as one of a longer list, for when the other side has more of them.
                    $content = Get-InforcerCanonicalValue $item; $single = @{ Path = "$path[$(Get-InforcerContentHash $content)]"; Id = $id; Value = $content }
                    foreach ($child in @($item.children)) { if ($child) { foreach ($fact in @(Get-InforcerCatalogFact $child $Scope)) { $fact.Single = $single; $fact } } }
                } else {
                    # ponytail: repeating items without a name, or with a name used twice, match on their whole content, so a changed item shows as one gone and one new.
                    $content = Get-InforcerCanonicalValue $item
                    @{ Path = "$path[$(Get-InforcerContentHash $content)]"; Id = $id; Value = $content }
                }
            }
            break
        }
        '*GroupSettingInstance' { foreach ($child in @($Instance.groupSettingValue.children)) { if ($child) { Get-InforcerCatalogFact $child $Scope } }; break }
        default { @{ Path = $path; Id = $id; Reason = "Setting type not supported: $($Instance.'@odata.type')" } }
    }
}

function Group-InforcerFactByValue {
    # Facts with the same value together, sorted on value. Not Group-Object: that reads text by culture and skips invisible characters.
    param($Facts)
    $groups = [System.Collections.Generic.SortedDictionary[string, object]]::new([System.StringComparer]::Ordinal)
    foreach ($f in $Facts) { if (-not $f) { continue }; if (-not $groups.ContainsKey("$($f.Value)")) { $groups["$($f.Value)"] = [System.Collections.Generic.List[object]]::new() }; $groups["$($f.Value)"].Add($f) }
    foreach ($g in $groups.Values) { , $g.ToArray() }
}

function Get-InforcerContentHash {
    param([string]$Text)
    # Not SHA256.HashData or Convert.ToHexString: PowerShell 7.0 does not have them.
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { 'sha256:' + ([System.BitConverter]::ToString($sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($Text))) -replace '-', '').Substring(0, 16).ToLowerInvariant() } finally { $sha.Dispose() }
}

function Get-InforcerCustomRuleFact {
    # The rules of a custom compliance policy, one by one. Nothing when the text is not such a list: then it is compared as text.
    param([string]$Text)
    $decoded = ConvertFrom-InforcerBase64Text -Value $Text; if ($decoded) { $Text = $decoded }
    if ($Text -notmatch '^\s*[\[{][\s\S]*"SettingName"') { return }
    try { $parsed = ConvertFrom-Json $Text -Depth 100 -ErrorAction Stop } catch { return }
    $rules = @(if ($parsed.Rules) { $parsed.Rules } else { $parsed }); $names = @($rules | ForEach-Object { "$($_.SettingName)" })
    if ($names -contains '' -or @($names | Sort-Object -Unique).Count -ne $names.Count) { return }
    foreach ($rule in $rules) {
        @{ Path = "customRules[$($rule.SettingName)].demand"; Value = "$($rule.Operator) $(Get-InforcerCanonicalValue $rule.Operand) ($($rule.DataType))" }
        # What the user reads, and anything else in the rule.
        $rest = [ordered]@{}; foreach ($p in $rule.PSObject.Properties) { if ($p.Name -notin 'SettingName', 'Operator', 'Operand', 'DataType' -and $null -ne $p.Value) { $rest[$p.Name] = $p.Value } }
        if ($rest.Count) { @{ Path = "customRules[$($rule.SettingName)].message"; Value = Get-InforcerCanonicalValue ([pscustomobject]$rest) } }
    }
}

function Set-InforcerUniquePolicyName {
    # Policies of one type with the same name get a part of their ID behind it: everything after this works with names.
    param([object[]]$Policies)
    foreach ($g in @($Policies | Group-Object { "$($_.inforcerPolicyTypeName)`0$(Get-InforcerFactPolicyName $_)" } | Where-Object Count -GT 1)) {
        foreach ($p in $g.Group) { $id = "$($p.id)"; if ($id) { $p | Add-Member -NotePropertyName PolicyName -NotePropertyValue "$(Get-InforcerFactPolicyName $p) ($($id.Substring(0, [math]::Min(8, $id.Length))))" -Force } }
    }
}

function Get-InforcerPropertyFact {
    # The set properties of a policy that is not Settings Catalog. Empty values are not settings.
    param($Object, [string]$Path = '', [switch]$OmitDefaults, [string]$LabelledBy)
    $always = 'createdDateTime', 'lastModifiedDateTime', 'modifiedDateTime', 'deletedDateTime', 'tenantId', 'msTenantId'
    $top = 'id', 'guid', 'identity', 'displayName', 'name', 'description', 'version', 'assignments', 'roleScopeTagIds', 'inforcerMetadata', 'inforcerAssignments',
        'readOnly', 'isAssigned', 'linkedComplianceScript', 'policyGuid', 'distinguishedName', 'exchangeObjectId', 'immutableId',
        'adminDisplayName', 'createdBy', 'lastModifiedBy', 'creationTimeUtc', 'modificationTimeUtc', 'whenCreated', 'whenChanged', 'whenCreatedUTC', 'whenChangedUTC', 'whenModified',
        'distributionStatus', 'distributionResults', 'completedLocations', 'objectVersion', 'priority', 'hashedScriptContent', 'deployedAppCount', 'dependentAppCount', 'supersededAppCount', 'supersedingAppCount', 'highestAvailableVersion', 'uploadState', 'publishingState'
    foreach ($property in $Object.PSObject.Properties) {
        $name = $property.Name; $value = $property.Value
        if (($LabelledBy -and $name -in 'omaUri', 'name', 'displayName', 'key', 'actionType' -and $value -ceq $LabelledBy) -or $name -in $always -or ($name -match '@odata' -and $name -notmatch '.\.@odata\.type$') -or (-not $Path -and $name -in $top)) { continue }
        if ($null -eq $value -or ($value -is [string] -and -not $value.Trim())) { continue }
        # In a compliance policy these mean "not configured", and one check is often spread over several policies.
        if ($OmitDefaults -and ($value -eq $false -or $value -in 'notConfigured', 'deviceDefault', 'unavailable')) { continue }
        $here = if ($Path) { "$Path.$name" } else { $name }
        if ($name -eq 'rulesContent' -and $value -is [string]) {
            $rules = @(Get-InforcerCustomRuleFact $value); if ($rules.Count) { $rules; continue }
        }
        if ($value -is [System.Management.Automation.PSCustomObject]) { Get-InforcerPropertyFact $value $here -OmitDefaults:$OmitDefaults; continue }
        if ($value -is [System.Collections.IList]) {
            $items = @($value | Where-Object { $null -ne $_ })
            if (-not $items.Count) { continue }
            # Protected apps: which app it is counts, not the number inforcer or Intune gives its entry.
            if ($name -eq 'apps' -and $items[0].mobileAppIdentifier) { $items = @($items | ForEach-Object { $a = $_.mobileAppIdentifier; @($a.bundleId, $a.packageId, $a.windowsAppId, $_.id | Where-Object { $_ })[0] } | Sort-Object -Unique); $value = $items }
            $labels = @($items | ForEach-Object { if ($_ -is [System.Management.Automation.PSCustomObject]) { foreach ($k in 'omaUri', 'name', 'displayName', 'key', 'actionType') { if ($_.$k -is [string] -and $_.$k) { $_.$k; break } } } })
            # Named items are compared one by one; without a unique name for each the list is one value.
            if ($labels.Count -eq $items.Count -and @($labels | Sort-Object -Unique).Count -eq $items.Count) {
                for ($i = 0; $i -lt $items.Count; $i++) {
                    $facts = @(Get-InforcerPropertyFact $items[$i] "$here[$($labels[$i])]" -OmitDefaults:$OmitDefaults -LabelledBy $labels[$i])
                    if ($facts.Count) { $facts }
                    # Nothing but a name: that it is there is the setting. A name with an empty value is not.
                    elseif (-not @($items[$i].PSObject.Properties | Where-Object { $_.Name -notmatch '@odata' -and $_.Value -cne $labels[$i] }).Count) { @{ Path = "$here[$($labels[$i])]"; Value = $labels[$i] } }
                }
                continue
            }
        }
        # The rule and action ids are generated per policy and mean nothing.
        $text = Get-InforcerCanonicalValue $value -SkipId:($name -like 'scheduledAction*'); $content = $null; $long = ''
        # A script inside a list, such as a detection rule of an app.
        if ($value -isnot [string] -and $text -match '(?i)(scriptContent|rulesContent)=') { $long = $text; $text = Get-InforcerCanonicalValue $value -SkipId:($name -like 'scheduledAction*') -HashScript }
        # What a script or profile says is for the report only: a file for an AI agent gets the hash, never the text.
        if ($name -match '(?i)scriptContent|rulesContent|^payload$' -and $value -is [string]) {
            $content = ConvertFrom-InforcerBase64Text -Value $value
            if (-not $content -and $value -notmatch '^[A-Za-z0-9+/=\s]+$') { $content = $value }   # already text; anything else is binary, such as a signed profile
        }
        if ($name -match '(?i)scriptContent|rulesContent|^payload$|largeIcon' -or $text.Length -gt 2000) { if (-not $long -and $name -notmatch '(?i)scriptContent|rulesContent|^payload$|largeIcon') { $long = $text }; $text = "$(Get-InforcerContentHash $text) ($($text.Length) characters)" }
        $fact = @{ Path = $here; Value = $text }
        if ($content) { $fact.Content = $content }
        if ($long) { $fact.Long = $long }   # a long list: the report shows it in full
        if ($value -is [System.Collections.IList] -and -not @($items | Where-Object { $_ -is [System.Management.Automation.PSCustomObject] }).Count) { $fact.Items = $items }
        $fact
    }
}

function Get-InforcerFactPolicyName {
    # displayName first; Add-InforcerPropertyAliases can leave it empty and fill PolicyName instead.
    param($Policy)
    if ($Policy.inforcerPolicyTypeName -in $script:InforcerEntryPolicyTypes) {
        $name = "$(@($Policy.friendlyName, $Policy.PolicyName, $Policy.displayName | Where-Object { $_ })[0])"
        if ("$($Policy.PolicyName)".StartsWith("$name (")) { $name = $Policy.PolicyName }   # made unique by Set-InforcerUniquePolicyName
        return $(if ($name -cmatch '^([A-Z][a-z]+){2,}$') { ConvertTo-InforcerWords $name } else { $name })
    }
    "$(@($Policy.PolicyName, $Policy.displayName, $Policy.friendlyName, $Policy.name | Where-Object { $_ })[0])"
}

function Get-InforcerNameWord {
    # The meaningful words of a policy name. Prefixes, numbering and tags say nothing.
    param([string]$Name)
    @(($Name.ToLowerInvariant() -replace '\[.*?\]', '' -split '[^a-z0-9]+' | Where-Object { $_ -and $_ -notmatch '^(cis|core|inforcer|policy|policies|allow|require|for|and|or|the|of|to|win|d|u|l\d|p\d|m365|ca\d*|\d+|v\d+)$' } | ForEach-Object { $_ -replace 's$', '' }) | Select-Object -Unique)
}

function Get-InforcerNameSimilarity {
    # 0 to 1: how many words of two policy names are the same. Takes the words, as every name is compared many times.
    param([string[]]$A, [string[]]$B)
    if (-not $A.Count -or -not $B.Count) { return 0.0 }
    $shared = 0; foreach ($word in $A) { if ($word -in $B) { $shared++ } }
    2 * $shared / ($A.Count + $B.Count)
}

function Get-InforcerNameMap {
    # The names of both sides, as one map per side. A name that two kinds of object share gets the kind behind it.
    param([hashtable]$Source, [hashtable]$Destination)
    $sides = @((Get-InforcerSideName $Source), (Get-InforcerSideName $Destination))
    $kinds = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($side in $sides) { foreach ($e in $side.Values) { if (-not $kinds[$e.Name]) { $kinds[$e.Name] = [System.Collections.Generic.HashSet[string]]::new() }; [void]$kinds[$e.Name].Add($e.Kind) } }
    foreach ($side in $sides) {
        $map = [System.Collections.Generic.Dictionary[string, string]]::new([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($e in $side.GetEnumerator()) { $map[$e.Key] = if ($kinds[$e.Value.Name].Count -gt 1) { "$($e.Value.Name) ($($e.Value.Kind))" } else { $e.Value.Name } }
        , $map
    }
}

function Get-InforcerSideName {
    # What the IDs of one side mean: its own policies, locations and labels by name, and with Microsoft Graph also its
    # groups, users and apps. The same thing has another ID in every tenant, so only the name can be compared.
    param([hashtable]$Doc)
    $guid = '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
    $map = [System.Collections.Generic.Dictionary[string, object]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $add = { param($Id, $Name, $Kind) if ("$Id" -match $guid -and $Name -and "$Name" -ne "$Id" -and -not "$Id".StartsWith('00000000-0000') -and -not $script:InforcerKnownIds.ContainsKey("$Id".ToLowerInvariant())) { $map["$Id"] = @{ Name = "$Name".Trim() -replace '\s', ' ' -creplace '[\[\]{};,=]', { [string][char]([int][char]$_.Value + 0xFEE0) }; Kind = $Kind } } }   # those characters separate values: their full-width form does not
    foreach ($p in @($Doc.Policies)) { if ($p) { $name = Get-InforcerFactPolicyName $p; & $add $p.id $name $p.inforcerPolicyTypeName; & $add $p.policyData.id $name $p.inforcerPolicyTypeName } }
    $kindOf = @{ GroupNameMap = 'group or user'; RoleNameMap = 'role'; LocationNameMap = 'Conditional Access Named Location'; AppNameMap = 'app' }
    foreach ($kind in $kindOf.Keys) { if ($Doc.GraphMaps.$kind) { foreach ($e in $Doc.GraphMaps.$kind.GetEnumerator()) { & $add $e.Key $e.Value $kindOf[$kind] } } }
    # A baseline or backup has no tenant of its own: its policies say which tenant they come from.
    foreach ($id in @($Doc.Tenant.msTenantId, $Doc.TenantId) + @($Doc.Policies.msTenantId | Select-Object -Unique)) { & $add $id 'ID of this tenant' 'tenant' }
    $map
}

function Set-InforcerFactName {
    # Replaces the IDs in a fact by their name. Raw keeps the value as it was.
    param([hashtable]$Fact, $Names)
    if ($Fact.Value -notmatch '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-' -and -not $Fact.Long) { return }
    $replace = { param($t) [regex]::Replace("$t", '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}', { param($m) if ($Names.ContainsKey($m.Value)) { $Names[$m.Value] } else { $m.Value } }) }
    if ($Fact.Long) {
        $Fact.Long = & $replace $Fact.Long
        $Fact.Value = if ("$($Fact.Value)".StartsWith('sha256:')) { "$(Get-InforcerContentHash $Fact.Long) ($($Fact.Long.Length) characters)" } else { & $replace $Fact.Value }
    } else {
        $text = & $replace $Fact.Value; if ($text -ceq $Fact.Value) { return }
        $Fact.Raw = $Fact.Value; $Fact.Value = $text
    }
    if ($Fact.Items) { $Fact.Items = @($Fact.Items | ForEach-Object { if ($_ -is [string]) { & $replace $_ } else { $_ } }) }
}

function Get-InforcerPolicyFact {
    # Every setting in a list of policies: Key (compared), Value, Policy, or Reason when it cannot be compared.
    param([object[]]$Policies, $Names = @{})
    $index = -1
    # A script or a very long value is compared by its hash; the report shows it in full.
    $shorten = {
        param($Fact)
        $text = "$($Fact.Value)"; $isScript = $Fact.Id -match '_script$'; if ($Fact.Choice -or $Fact.Items -or $Fact.Reason -or -not $text -or ($text.Length -le 2000 -and -not $isScript)) { return }
        $content = ConvertFrom-InforcerBase64Text -Value $text; if (-not $content -and $isScript) { $content = $text }
        if ($content) { $Fact.Content = $content } else { $Fact.Long = $text }
        $Fact.Remove('Raw'); $Fact.Value = "$(Get-InforcerContentHash $text) ($($text.Length) characters)"
    }
    foreach ($policy in $Policies) {
        $index++
        $type = "$($policy.inforcerPolicyTypeName)"; $data = $policy.policyData
        $name = Get-InforcerFactPolicyName $policy
        $base = @{ Policy = $name; PolicyIndex = $index; Type = $type; Product = $policy.product; Area = $policy.primaryGroup; Merged = $true }
        if ($null -eq $data) { $base + @{ Key = "missing|$index"; Path = ''; Reason = 'inforcer returned no settings for this policy' }; continue }
        # Live, inforcer wraps its own entries in 'data'; a snapshot has only what is inside.
        if ($data.data -is [System.Management.Automation.PSCustomObject] -and -not @($data.PSObject.Properties.Name | Where-Object { $_ -notin 'data', 'policyGuid' }).Count) { $data = $data.data }
        $odata = "$($data.'@odata.type')" -replace '^#microsoft\.graph\.', ''
        if (@($data.settings | Where-Object { $_.settingInstance }).Count) {
            foreach ($setting in @($data.settings)) {
                foreach ($fact in @(Get-InforcerCatalogFact $setting.settingInstance '')) { if ($fact.Value) { Set-InforcerFactName $fact $Names }
                    # An item can be named after the tenant: the same item has another name in every tenant.
                    if ($fact.Path -match '\[[0-9a-fA-F]{8}-') { $fact.Path = [regex]::Replace($fact.Path, '(?<=\[)[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}(?=\])', { param($m) if ($Names[$m.Value]) { $Names[$m.Value] } else { $m.Value } }) }
                    & $shorten $fact
                    if ($fact.Single -and -not $fact.Single.Key) { Set-InforcerFactName $fact.Single $Names; & $shorten $fact.Single; $fact.Single.Key = "catalog|$($data.platforms)|$($fact.Single.Path)".ToLowerInvariant() }
                    $base + $fact + @{ Key = "catalog|$($data.platforms)|$($fact.Path)".ToLowerInvariant() } }
            }
            continue
        }
        $base.Merged = $type -in $script:InforcerMergedPolicyTypes -and $odata -notmatch 'CustomConfiguration$'
        $item = if ($type -eq 'Self Service Policy') { "$($data.productName) ($($data.productId))" } elseif ($type -eq 'Group Settings') { $data.templateId }
        $prefix = "$type|$odata|$item|$(if (-not $base.Merged) { $index })"
        # Windows custom profiles: every OMA-URI is a setting of its own, whichever profile holds it.
        if ($odata -eq 'windows10CustomConfiguration') {
            $base.Merged = $true
            foreach ($oma in @($data.omaSettings)) {
                $text = Get-InforcerCanonicalValue $oma.value; $fact = @{ Path = $oma.omaUri; Key = "oma|$($oma.omaUri)".ToLowerInvariant(); Value = $text }
                if ($text.Length -gt 2000) { $fact.Long = $text; $fact.Value = "$(Get-InforcerContentHash $text) ($($text.Length) characters)" }   # can be a whole script or template
                $base + $fact
            }
            continue
        }
        foreach ($fact in @(Get-InforcerPropertyFact $data -OmitDefaults:($type -eq 'Device Compliance Policy'))) {
            if (-not $fact -or ($data.linkedComplianceScript -and $fact.Path -match 'deviceComplianceScriptId$')) { continue }
            if ($type -in $script:InforcerEntryPolicyTypes -and $fact.Path -cmatch '^[A-Z]\w+\.id$') { continue }   # the ID of the entry: 'Sms' live, 'Inforcer-12-9' in a snapshot
            Set-InforcerFactName $fact $Names
            if ($item) { $fact.Path = "$item / $($fact.Path)" }
            $base + $fact + @{ Key = "$prefix|$($fact.Path)" }
        }
        # A custom compliance policy points to its script by ID: the name is what can be compared.
        if ($data.linkedComplianceScript) { $base + @{ Path = 'linkedComplianceScript'; Key = "$prefix|linkedComplianceScript"; Value = "$($data.linkedComplianceScript)" } }
        # A tenant that is read live has its users. Snapshots, and so baselines and backups, have not.
        $users = $data.conditions.users
        if ($type -eq 'Conditional Access Policy' -and -not @($users.PSObject.Properties | Where-Object { $_.Name -match '^(include|exclude)' -and @($_.Value | Where-Object { $_ }).Count }).Count) { $base + @{ Path = 'conditions.users'; Key = "$prefix|conditions.users"; Reason = 'The data does not contain the users, groups and exclusions of this Conditional Access policy' } }
    }
}

function Compare-InforcerPolicySettings {
    <#
    .SYNOPSIS
        Compares what two sets of policies configure and returns the model behind -AgentFile (Private helper).
    .DESCRIPTION
        Every setting on the source side ends in exactly one group: same, different, onlyInOld or notComparable.
        The onlyInOld count covers two lists: onlyInOld and withoutCounterpart (whole policies).
        A setting with several values is only "same" when both sides have exactly the same values.
        Policies that are separate objects are paired one to one within their type, on content and name. For
        Conditional Access, equal content is not enough: snapshots lack the users, so a policy for admins and one
        for guests can look the same.
    .PARAMETER Source
        DocData hashtable of the side to move from. GraphMaps (optional) holds names from Microsoft Graph.
    .PARAMETER Destination
        DocData hashtable of the side to move to. With ScopeIds, the policies outside it only count where they hold
        a setting the source has: the detail leaves out what else they set.
    .PARAMETER IncludeDetail
        Also return what the report needs and the file leaves out: the settings that are the same, and every fact.
    .OUTPUTS
        Ordered dictionary, ready for ConvertTo-Json.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][hashtable]$Source,
        [Parameter(Mandatory)][hashtable]$Destination,
        [switch]$IncludeDetail
    )

    $oldPolicies = @($Source.Policies | Where-Object { $_ }); $newPolicies = @($Destination.Policies | Where-Object { $_ })
    Set-InforcerUniquePolicyName $oldPolicies; Set-InforcerUniquePolicyName $newPolicies
    $names = @(Get-InforcerNameMap $Source $Destination)
    $old = @(Get-InforcerPolicyFact $oldPolicies $names[0]); $new = @(Get-InforcerPolicyFact $newPolicies $names[1])
    # A group with one unnamed item reads as plain settings, so a changed value is one difference. Next to a list of such items it is one of the list.
    $lists = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($f in @($old) + @($new)) { if ($f.Key -match '^(catalog\|.*)\[sha256:[^\[\]]*\]$') { [void]$lists.Add($Matches[1]) } }
    if ($lists.Count) {
        $asList = {
            param($Facts) $seen = [System.Collections.Generic.HashSet[object]]::new()
            foreach ($f in $Facts) {
                if (-not $f.Single -or -not $lists.Contains(($f.Single.Key -replace '\[sha256:[^\[\]]*\]$', ''))) { $f; continue }
                if ($seen.Add($f.Single)) { $item = $f.Single.Clone(); foreach ($k in 'Policy', 'PolicyIndex', 'Type', 'Product', 'Area', 'Merged') { $item[$k] = $f[$k] }; $item }
            }
        }
        $old = @(& $asList $old); $new = @(& $asList $new)
    }

    # ── Pair separate objects: same type, most equal settings first ──
    $minimumSimilarity = 0.5
    $objects = { param($Facts) $h = @{}; foreach ($f in $Facts) { if ($f.Merged -or $f.Reason) { continue }; if (-not $h.ContainsKey($f.PolicyIndex)) { $h[$f.PolicyIndex] = @{ Type = ($f.Key -split '\|')[0, 1] -join '|'; Name = $f.Policy; Words = @(Get-InforcerNameWord $f.Policy); Set = [System.Collections.Generic.HashSet[string]]::new() } }; [void]$h[$f.PolicyIndex].Set.Add("$($f.Path)=$($f.Value)") }; $h }
    $oldObjects = & $objects $old; $newObjects = & $objects $new
    $candidates = foreach ($o in $oldObjects.Keys) {
        foreach ($n in $newObjects.Keys) {
            if ($oldObjects[$o].Type -ne $newObjects[$n].Type) { continue }
            $shared = 0; foreach ($x in $oldObjects[$o].Set) { if ($newObjects[$n].Set.Contains($x)) { $shared++ } }
            $similarity = $shared / ($oldObjects[$o].Set.Count + $newObjects[$n].Set.Count - $shared)
            $nameSimilarity = if ($oldObjects[$o].Name -eq $newObjects[$n].Name) { 1.0 } else { Get-InforcerNameSimilarity $oldObjects[$o].Words $newObjects[$n].Words }
            # The same ID is the same policy, whatever happened to its name or content.
            $id = "$($oldPolicies[$o].id)"; $sameId = $id -match '^[0-9a-f]{8}-' -and $id -eq "$($newPolicies[$n].id)"
            $pairs = if ($sameId) { $true } elseif ($oldObjects[$o].Type -like 'Conditional Access Policy|*') { $nameSimilarity -ge 0.6 -or ($nameSimilarity -ge 0.4 -and $similarity -ge $minimumSimilarity) }
                     elseif ($oldObjects[$o].Type -match '^[^|]*(Apps?|Script)\b') {
                         # Two apps or scripts share nearly every property and still have nothing to do with each other: only the name or the file itself counts.
                         $nameSimilarity -ge 0.6 -or @($oldObjects[$o].Set | Where-Object { $_ -match '^((detection|remediation)?scriptContent|bundleId|packageId|packageIdentifier)=' -and $newObjects[$n].Set.Contains($_) }).Count
                     }
                     else { $similarity -ge $minimumSimilarity -or $nameSimilarity -ge 0.6 }
            [PSCustomObject]@{ Old = $o; New = $n; Similarity = $similarity; Rank = $similarity + $nameSimilarity + $(if ($sameId) { 10 } else { 0 }); Pairs = $pairs; Near = $nameSimilarity -ge 0.4 -or ($similarity -ge 0.4 -and $oldObjects[$o].Type -notlike 'Conditional Access Policy|*') }
        }
    }
    $pairOfOld = @{}; $pairOfNew = @{}
    foreach ($c in @($candidates | Where-Object Pairs | Sort-Object @{ E = 'Rank'; Descending = $true }, Old, New)) {
        if ($pairOfOld.ContainsKey($c.Old) -or $pairOfNew.ContainsKey($c.New)) { continue }
        $pairOfOld[$c.Old] = $c; $pairOfNew[$c.New] = $c
    }

    $byPolicy = { param($Facts) $h = @{}; foreach ($f in $Facts) { if (-not $h.ContainsKey($f.PolicyIndex)) { $h[$f.PolicyIndex] = [System.Collections.Generic.List[object]]::new() }; $h[$f.PolicyIndex].Add($f) }; $h }
    $oldBy = & $byPolicy $old; $newBy = & $byPolicy $new; $newAll = $new

    # ── Rules run in order of priority: compare their place among the paired ones, not the number ──
    foreach ($type in @($pairOfOld.Values | Group-Object { $oldObjects[$_.Old].Type })) {
        $ranked = @($type.Group | Where-Object { $null -ne $oldPolicies[$_.Old].policyData.priority -and $null -ne $newPolicies[$_.New].policyData.priority } | Sort-Object Old)
        $o = @($ranked | ForEach-Object { [long]$oldPolicies[$_.Old].policyData.priority }); $n = @($ranked | ForEach-Object { [long]$newPolicies[$_.New].policyData.priority })
        for ($i = 0; $i -lt $ranked.Count; $i++) {
            $place = foreach ($list in $o, $n) { 1 + @($list | Where-Object { $_ -lt $list[$i] }).Count }
            if ($place[0] -eq $place[1]) { continue }
            foreach ($side in 0, 1) {
                $like = $(if ($side) { $newBy[$ranked[$i].New] } else { $oldBy[$ranked[$i].Old] })[0]
                $fact = @{ Path = 'priority'; Key = "$(($like.Key -split '\|', 5)[0..3] -join '|')|priority"; Value = "Place $($place[$side]) of $($ranked.Count) (priority $(($o, $n)[$side][$i]))" }
                foreach ($k in 'Policy', 'PolicyIndex', 'Type', 'Product', 'Area', 'Merged') { $fact[$k] = $like[$k] }
                if ($side) { $new += $fact } else { $old += $fact }
            }
        }
    }

    # ── The users of a Conditional Access policy are only comparable when both sides have them ──
    $isUsers = { $_.Path -eq 'conditions.users' -or "$($_.Path)".StartsWith('conditions.users.') }
    $drop = [System.Collections.Generic.HashSet[object]]::new(); $oldUsers = [System.Collections.Generic.List[object]]::new(); $newUsers = [System.Collections.Generic.List[object]]::new()
    foreach ($c in $pairOfOld.Values) {
        if ($oldObjects[$c.Old].Type -notlike 'Conditional Access Policy|*') { continue }
        $o = @($oldBy[$c.Old] | Where-Object $isUsers); $n = @($newBy[$c.New] | Where-Object $isUsers)
        $noOld = [bool]@($o | Where-Object Reason).Count; if ($noOld -eq [bool]@($n | Where-Object Reason).Count) { continue }
        $known = [ordered]@{}; foreach ($f in $(if ($noOld) { $n } else { $o })) { $known[$f.Path] = $(if ($f.Long) { $f.Long } else { $f.Value }) }
        $fact = @(if ($noOld) { $n } else { $o })[0].Clone(); foreach ($k in 'Value', 'Items', 'Raw', 'Long') { $fact.Remove($k) }
        $fact.Path = 'conditions.users'; $fact.Key = "$(($fact.Key -split '\|', 5)[0..3] -join '|')|conditions.users"
        $fact.Reason = "Only the $(if ($noOld) { 'new' } else { 'old' }) side has the users, groups and exclusions of this Conditional Access policy"
        foreach ($f in $(if ($noOld) { $n } else { $o })) { [void]$drop.Add($f) }; if ($noOld) { $newUsers.Add($fact) } else { $oldUsers.Add($fact) }
        foreach ($f in @($o) + @($n) + $fact) { if ($f.Reason) { $f.Users = $known; $f.Reason = $fact.Reason } }
        $fact.HasUsers = $true
    }
    if ($drop.Count) { $old = @($old | Where-Object { -not $drop.Contains($_) }) + $oldUsers; $new = @($new | Where-Object { -not $drop.Contains($_) }) + $newUsers }
    $nearOf = @{}; foreach ($c in $candidates) { if ($c.Near) { if (-not $nearOf.ContainsKey($c.Old)) { $nearOf[$c.Old] = [System.Collections.Generic.List[object]]::new() }; $nearOf[$c.Old].Add($c) } }

    # ── Index the new side; a paired object is looked up under the key of its old partner ──
    $newByKey = [hashtable]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($f in $new) {
        $key = $f.Key
        if (-not $f.Merged) {
            if (-not $pairOfNew.ContainsKey($f.PolicyIndex)) { continue }
            $parts = $key -split '\|', 5; $parts[3] = "$($pairOfNew[$f.PolicyIndex].Old)"; $key = $parts -join '|'
        }
        if (-not $newByKey.ContainsKey($key)) { $newByKey[$key] = [System.Collections.Generic.List[object]]::new() }
        $newByKey[$key].Add($f)
    }
    $oldByKey = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($f in $old) { if (-not $oldByKey.Contains($f.Key)) { $oldByKey[$f.Key] = [System.Collections.Generic.List[object]]::new() }; $oldByKey[$f.Key].Add($f) }

    $values = {
        param($Facts)
        foreach ($g in @(Group-InforcerFactByValue $Facts)) {
            $f = $g[0]
            $entry = [ordered]@{ value = $f.Value }
            if ($f.Choice) { $label = (Resolve-InforcerSettingName -SettingDefinitionId $f.Id -ChoiceValue $f.Value).ValueLabel; if ($label -and $label -ne $f.Value) { $entry.label = $label } }
            $entry.policies = @($g.Policy | Select-Object -Unique)
            $entry
        }
    }
    $groups = @{ same = [System.Collections.Generic.List[object]]::new(); different = [System.Collections.Generic.List[object]]::new(); onlyInOld = [System.Collections.Generic.List[object]]::new(); notComparable = [System.Collections.Generic.List[object]]::new() }
    $placeholder = '(?i)@(contoso|fabrikam|example|domain|yourdomain|company)\.|\b(contoso|fabrikam|yourdomain)\b|^\[(enter|your|insert) '
    # Only capitals and spaces differ, or the order where it says nothing: pairs (a=1,b=2) and the lists below. Any other text runs in its own order.
    $unordered = 'userrights_|allow|block|den(y|ied)|exclu|prevent|urls|users$'
    $loose = {
        param($t) $t = "$t".ToLowerInvariant().Trim() -replace '\s*([,;])\s*', '$1' -replace '\s+', ' '
        $parts = $t -split '[,;]'; if ($parts.Count -gt 1 -and -not @($parts | Where-Object { $_ -notmatch '^[\w.-]+=[^=]*$' }).Count) { [array]::Sort($parts, [System.StringComparer]::Ordinal); $parts -join ',' } else { $t }
    }
    $sorted = { param($Items) $list = [string[]]@($Items | ForEach-Object { "$_" }); [array]::Sort($list, [System.StringComparer]::Ordinal); , $list }
    $longNew = [System.Collections.Generic.List[object]]::new()
    $strengthName = @{}; foreach ($f in $new) { if ($f.Path -eq 'grantControls.authenticationStrength.displayName') { $strengthName[$f.PolicyIndex] = $f.Value } }
    $matchedNew = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $policyMap = @{}; $alone = [ordered]@{}; $aloneCount = @{}
    foreach ($key in $oldByKey.Keys) {
        $o = $oldByKey[$key]; $n = $newByKey[$key]; $first = $o[0]
        $entry = [ordered]@{
            product = $first.Product; area = $first.Area; type = $first.Type
            setting = $(if ($first.Id) { (Resolve-InforcerSettingName -SettingDefinitionId $first.Id).DisplayName } else { $first.Path })
        }
        if ($first.Id) { $entry.id = $first.Path }
        $reason = @(@($o) + @($n) | Where-Object { $_.Reason })[0].Reason
        if ($n) { [void]$matchedNew.Add($key) }
        if ($reason) { $group = 'notComparable'; $entry.reason = $reason; $entry.policies = @($o.Policy | Select-Object -Unique); if ($first.Users) { $entry.values = $first.Users } }
        elseif (-not $n) { $group = 'onlyInOld'; $entry.old = @(& $values $o); if ($first.Path -eq 'grantControls.builtInControls' -and $pairOfOld.ContainsKey($first.PolicyIndex) -and $strengthName[$pairOfOld[$first.PolicyIndex].New]) { $entry.note = "The new policy asks for the authentication strength '$($strengthName[$pairOfOld[$first.PolicyIndex].New])' instead" } }
        else {
            $entry.old = @(& $values $o); $entry.new = @(& $values $n)
            if ([System.Linq.Enumerable]::SequenceEqual((& $sorted $entry.old.value), (& $sorted $entry.new.value))) { $group = 'same' }
            else {
                $group = 'different'
                if ($entry.old.Count -gt 1 -or $entry.new.Count -gt 1) {
                    $entry.note = "Several values within $(if ($entry.old.Count -gt 1 -and $entry.new.Count -gt 1) { 'both sides' } elseif ($entry.old.Count -gt 1) { 'the old side' } else { 'the new side' }): what applies depends on the assignments"
                } elseif ($first.Items -and $n[0].Items -and [System.Linq.Enumerable]::SequenceEqual((& $sorted $first.Items), (& $sorted $n[0].Items))) {
                    $entry.note = if ($first.Path -match $unordered) { 'Same items in another order' } else { 'The items are the same, in another order' }
                } elseif ([string]::Equals((& $loose $entry.old[0].value), (& $loose $entry.new[0].value))) { $entry.note = 'Same text apart from capitals, spaces or the order of pairs' }
                if (-not $entry.note -and "$($entry.new.value)" -match $placeholder) { $entry.note = 'The new value looks like an example: fill in your own' }
                # A long list is only readable as what goes and what comes. The old value stays whole: it is needed to go back.
                if ($entry.old.Count -eq 1 -and $entry.new.Count -eq 1 -and $first.Items -and $n[0].Items -and [math]::Max(@($first.Items).Count, @($n[0].Items).Count) -gt 10) {
                    $longNew.Add(@{ Entry = $entry; Value = $n[0].Value })
                    $entry.new[0].value = "[$(@($n[0].Items).Count) items]"
                    $was = [System.Collections.Generic.HashSet[string]]::new([string[]]@($first.Items)); $is = [System.Collections.Generic.HashSet[string]]::new([string[]]@($n[0].Items))
                    $entry.removedItems = @($first.Items | Where-Object { -not $is.Contains("$_") }); $entry.addedItems = @($n[0].Items | Where-Object { -not $was.Contains("$_") })
                }
            }
        }
        # A policy without a counterpart is one item with all its settings: listing each setting apart makes the file far too long.
        if ($group -eq 'onlyInOld' -and -not $first.Merged -and -not $pairOfOld.ContainsKey($first.PolicyIndex)) {
            if (-not $alone.Contains("$($first.PolicyIndex)")) { $alone["$($first.PolicyIndex)"] = [ordered]@{ product = $first.Product; type = $first.Type; policy = $first.Policy; candidates = @($nearOf[$first.PolicyIndex] | Where-Object { $_ } | Sort-Object @{ E = 'Rank'; Descending = $true } | Select-Object -First 3 | ForEach-Object { $newObjects[$_.New].Name }); settings = [ordered]@{} } }
            $alone["$($first.PolicyIndex)"].settings[$first.Path] = $first.Value
            $aloneCount[$first.Product]++
        } else { $groups[$group].Add($entry) }
        foreach ($p in @($o.PolicyIndex | Select-Object -Unique)) {
            if (-not $policyMap.ContainsKey($p)) { $policyMap[$p] = @{ same = 0; different = 0; onlyInOld = 0; notComparable = 0; New = @{} } }
            $policyMap[$p][$group]++
            foreach ($m in @($n | Where-Object { $_ } | ForEach-Object { $_.Policy } | Select-Object -Unique)) { $policyMap[$p].New[$m]++ }
        }
    }

    # A short reference per item, so a decision can point at it.
    foreach ($list in @{ P = 'D'; L = $groups.different }, @{ P = 'O'; L = $groups.onlyInOld }, @{ P = 'W'; L = @($alone.Values) }) {
        $number = 0; foreach ($item in $list.L) { $number++; $item.Insert(0, 'ref', "$($list.P)$number") }
    }

    # ── The new side: what it adds, per policy ──
    $unknownNew = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::OrdinalIgnoreCase)
    $added = foreach ($f in $new) {
        if ($f.Merged) { if ($matchedNew.Contains($f.Key)) { continue } }
        elseif ($pairOfNew.ContainsKey($f.PolicyIndex)) { $parts = $f.Key -split '\|', 5; $parts[3] = "$($pairOfNew[$f.PolicyIndex].Old)"; if ($matchedNew.Contains($parts -join '|')) { continue } }
        if (-not $f.Reason) { $f; continue }
        # Only here, and not in the data: say so. Without its users or without all its settings a policy is reported elsewhere.
        if (-not $f.Path -or $f.Path -eq 'conditions.users' -or ($null -ne $Destination.ScopeIds -and -not $pairOfNew.ContainsKey($f.PolicyIndex) -and -not $Destination.ScopeIds.Contains("$($newPolicies[$f.PolicyIndex].id)"))) { continue }
        if ($unknownNew.Contains($f.Key)) { $unknownNew[$f.Key].policies = @(@($unknownNew[$f.Key].policies) + $f.Policy | Select-Object -Unique); continue }
        $entry = [ordered]@{ product = $f.Product; area = $f.Area; type = $f.Type; setting = $(if ($f.Id) { (Resolve-InforcerSettingName -SettingDefinitionId $f.Id).DisplayName } else { $f.Path }) }
        if ($f.Id) { $entry.id = $f.Path }; $entry.reason = $f.Reason; $entry.side = 'new'; $entry.policies = @($f.Policy); $unknownNew[$f.Key] = $entry
    }
    foreach ($entry in $unknownNew.Values) { $groups.notComparable.Add($entry) }
    $addedByPolicy = @($added | Group-Object PolicyIndex -AsHashTable)[0]
    $newList = [System.Collections.Generic.List[object]]::new()
    for ($i = 0; $i -lt $newPolicies.Count; $i++) {
        $count = if ($addedByPolicy) { @($addedByPolicy[$i] | Where-Object { $_ }).Count } else { 0 }
        $newList.Add([ordered]@{ product = $newPolicies[$i].product; area = $newPolicies[$i].primaryGroup; type = $newPolicies[$i].inforcerPolicyTypeName; policy = Get-InforcerFactPolicyName $newPolicies[$i]; newSettings = $count })
        # What is new, with its value. The types that decide who gets in show everything, also what the old side has
        # too: a missing state reads as no state.
        if ($newPolicies[$i].inforcerPolicyTypeName -match '^(Conditional Access|Device Compliance Policy|Managed App)') {
            $newList[-1].settings = [ordered]@{}; foreach ($f in @($newBy[$i] | Where-Object { $_ -and -not $_.Reason })) { $newList[-1].settings[$f.Path] = $f.Value }
        } elseif ($count) {
            $newList[-1].settings = [ordered]@{}
            foreach ($f in @($addedByPolicy[$i])) {
                $label = $f.Path; $text = "$($f.Value)"
                if ($f.Id) {
                    $label = (Resolve-InforcerSettingName -SettingDefinitionId $f.Id).DisplayName
                    if ($f.Choice) { $choice = (Resolve-InforcerSettingName -SettingDefinitionId $f.Id -ChoiceValue $text).ValueLabel; if ($choice) { $text = $choice } }
                }
                if ($newList[-1].settings.Contains($label)) { $label = "$label ($($f.Path))" }
                $newList[-1].settings[$label] = if ($text.Length -gt 200) { $text.Substring(0, 200) + '...' } else { $text }
            }
        }
    }

    # ── What the new side needs first ──
    $guid = '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
    $builtInQuarantine = 'AdminOnlyAccessPolicy', 'DefaultFullAccessPolicy', 'DefaultFullAccessWithNotificationPolicy', 'NotificationEnabledPolicy'
    $nameById = @{}; foreach ($p in $newPolicies) { if ("$($p.id)" -match $guid) { $nameById["$($p.id)"] = Get-InforcerFactPolicyName $p } }
    foreach ($p in $newPolicies) { if ($p.inforcerPolicyTypeName -eq 'Conditional Access Authentication Strengths') { $nameById[(Get-InforcerFactPolicyName $p)] = Get-InforcerFactPolicyName $p } }
    # These two are met by any policy of the type.
    $providedBy = @{}
    foreach ($p in $newPolicies) {
        $k = switch ($p.inforcerPolicyTypeName) { 'Managed App Policies' { 'App protection policy' } 'Device Compliance Policy' { 'Compliance policy for every targeted platform' } }
        if ($k) { $providedBy[$k] = (@($providedBy[$k], (Get-InforcerFactPolicyName $p)) | Where-Object { $_ }) -join ', ' }
    }
    $needs = foreach ($f in $newAll) {
        if ($f.Reason) { continue }
        foreach ($v in @("$(if ($f.Raw) { $f.Raw } else { $f.Value })".Trim('[', ']') -split ', ')) {
            $kind = if ($f.Path -match 'quarantineTag$') { if ($v -and $v -notin $builtInQuarantine) { 'Quarantine policy' } }
                    elseif ($f.Type -eq 'Conditional Access Policy' -and $v -eq 'compliantDevice') { 'Compliance policy for every targeted platform' }
                    elseif ($f.Type -eq 'Conditional Access Policy' -and $v -in 'compliantApplication', 'approvedApplication') { 'App protection policy' }
                    elseif ($v -match $guid -and -not $f.Id -and $f.Path -notmatch '(?i)template') {
                        switch -Regex ($f.Path) { 'Locations$' { 'Named location'; break } 'authenticationStrength' { 'Authentication strength'; break } 'termsOfUse' { 'Terms of use'; break } 'Applications$' { 'Application'; break } '(?i)group|target' { 'Group'; break } '(?i)app' { 'Application'; break } default { 'Other reference' } }
                    }
            if ($kind -and $v -ne [guid]::Empty.Guid) { [PSCustomObject]@{ kind = $kind; value = $v; name = $(if ($kind -eq 'Authentication strength') { $strengthName[$f.PolicyIndex] }); inNewSide = $(if ($providedBy[$kind]) { $providedBy[$kind] } elseif ($kind -in 'Named location', 'Authentication strength', 'Terms of use') { $nameById[$v] }); policy = $f.Policy } }
        }
    }
    $dependencies = @($needs | Group-Object kind, value | Sort-Object Name | ForEach-Object { $d = $_.Group[0]; [ordered]@{ kind = $d.kind; value = $d.value; name = $d.name; policyInNewSide = $(if ($d.inNewSide) { $d.inNewSide } elseif ($d.name) { $nameById[$d.name] }); neededBy = @($_.Group.policy | Select-Object -Unique) } })

    $placeholders = @(@($old | ForEach-Object { $_.Side = 'old'; $_ }) + @($new | ForEach-Object { $_.Side = 'new'; $_ }) | Where-Object { -not $_.Reason -and "$($_.Value)" -match $placeholder } | ForEach-Object { [ordered]@{ side = $_.Side; policy = $_.Policy; setting = $_.Path; value = $_.Value } })

    # ── Completeness ──
    $onlyInOldCount = $groups.onlyInOld.Count + [int]($aloneCount.Values | Measure-Object -Sum).Sum
    $counted = $groups.same.Count + $groups.different.Count + $onlyInOldCount + $groups.notComparable.Count - $unknownNew.Count
    $reasons = [System.Collections.Generic.List[string]]::new()
    foreach ($side in @{ N = 'old'; P = $oldPolicies }, @{ N = 'new'; P = $newPolicies }) {
        if (-not $side.P.Count) { $reasons.Add("The $($side.N) side has no policies") }
        $empty = @($side.P | Where-Object { $null -eq $_.policyData })
        if ($empty.Count) { $reasons.Add("$($empty.Count) policies on the $($side.N) side came without settings: $(@($empty | ForEach-Object { Get-InforcerFactPolicyName $_ }) -join '; ')") }
    }
    if ($counted -ne $oldByKey.Count) { $reasons.Add("$($oldByKey.Count) settings were read, $counted were grouped") }

    $describe = {
        param($Doc, $Policies)
        $byProduct = [ordered]@{}; foreach ($g in @($Policies | Group-Object product | Sort-Object Name)) { $byProduct[$g.Name] = $g.Count }
        [ordered]@{
            name = $(if ($Doc.BaselineName) { $Doc.BaselineName } elseif ($Doc.Tenant.tenantFriendlyName) { $Doc.Tenant.tenantFriendlyName } else { "$($Doc.TenantId)" })
            kind = $(if ($Doc.BaselineName) { 'baseline' } else { 'tenant' }); id = "$($Doc.TenantId)"; policyCount = $Policies.Count; policiesPerProduct = $byProduct
            oldestSnapshot = $(if ($Doc.OldestSnapshot) { $Doc.OldestSnapshot.ToString('o') }); newestSnapshot = $(if ($Doc.NewestSnapshot) { $Doc.NewestSnapshot.ToString('o') })
        }
    }
    $countPer = { param($Name) $r = [ordered]@{}; foreach ($g in 'same', 'different', 'onlyInOld', 'notComparable') { $r[$g] = @($groups[$g] | Where-Object { $_.product -eq $Name }).Count }; $r.onlyInOld += [int]$aloneCount[$Name]; $r }
    $perProduct = [ordered]@{}
    foreach ($product in @(@($old.Product) + @($new.Product) | Where-Object { $_ } | Sort-Object -Unique)) { $perProduct[$product] = & $countPer $product; $perProduct[$product].newSettings = @($added | Where-Object { $_.Product -eq $product } | ForEach-Object { $_.Key } | Select-Object -Unique).Count }

    $result = [ordered]@{
        format = 'InforcerMigrationComparison'; schemaVersion = 1; moduleVersion = "$($MyInvocation.MyCommand.Module.Version)"; generatedAt = [datetime]::UtcNow.ToString('o')
        complete = (-not $reasons.Count); incompleteReasons = @($reasons)
        from = & $describe $Source $oldPolicies; to = & $describe $Destination $newPolicies
        counts = [ordered]@{ settingsInOld = $oldByKey.Count; same = $groups.same.Count; different = $groups.different.Count; onlyInOld = $onlyInOldCount; notComparable = $groups.notComparable.Count; newSettings = @($added.Key | Select-Object -Unique).Count }
        countsPerProduct = $perProduct
        different = @($groups.different); onlyInOld = @($groups.onlyInOld); withoutCounterpart = @($alone.Values); notComparable = @($groups.notComparable)
        policyMap = @(for ($i = 0; $i -lt $oldPolicies.Count; $i++) {
                $m = $policyMap[$i]; $pair = $pairOfOld[$i]
                $row = [ordered]@{ product = $oldPolicies[$i].product; type = $oldPolicies[$i].inforcerPolicyTypeName; oldPolicy = Get-InforcerFactPolicyName $oldPolicies[$i] }
                foreach ($g in 'same', 'different', 'onlyInOld', 'notComparable') { $row[$g] = $(if ($m) { $m[$g] } else { 0 }) }
                if ($pair) { $row.similarity = [math]::Round($pair.Similarity, 2) }
                $row.newPolicies = @($(if ($m) { $m.New.GetEnumerator() | Sort-Object @{ E = 'Value'; Descending = $true }, Name | ForEach-Object { [ordered]@{ policy = $_.Key; settings = $_.Value } } }))
                $row
            })
        newPolicies = @($newList)
        dependencies = $dependencies; placeholders = $placeholders
        manualChecks = @(
            'Assignments, groups and assignment filters: not compared here. Write down the current ones before anything changes.'
            if (@(@($old) + @($new) | Where-Object { $_.Reason -and $_.Path -eq 'conditions.users' }).Count) { 'Conditional Access users and exclusions, including emergency access accounts: not in the data.' }
            'Policies paired by similarity are the closest match on content and name, not a confirmed replacement. For Conditional Access, check that both apply to the same people.'
        )
    }
    if ($IncludeDetail) {
        $keepNew = [System.Collections.Generic.HashSet[int]]::new()
        for ($i = 0; $i -lt $newPolicies.Count; $i++) { if ($null -eq $Destination.ScopeIds -or $Destination.ScopeIds.Contains("$($newPolicies[$i].id)") -or $pairOfNew.ContainsKey($i)) { [void]$keepNew.Add($i) } }
        $fullNew = @{}; foreach ($x in $longNew) { $fullNew[$x.Entry.ref] = $x.Value }   # the file shortens a long list, the report does not
        $result.detail = @{
            fullNew = $fullNew
            same = $groups.same; added = @($added | Where-Object { $keepNew.Contains($_.PolicyIndex) }); oldFacts = $old; newFacts = @($new | Where-Object { $keepNew.Contains($_.PolicyIndex) -or $matchedNew.Contains($_.Key) })
            oldPolicies = $oldPolicies; newPolicies = $newPolicies; outOfScope = $newPolicies.Count - $keepNew.Count
        }
    }
    $result
}
