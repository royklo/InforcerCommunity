# PolicySettings.Tests.ps1
# Compare-InforcerPolicySettings: the setting-by-setting comparison behind Compare-InforcerEnvironments -AgentFile.
# Most cases guard against a wrong "same". Fixtures are anonymised; no network calls.

BeforeAll {
    Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
    Import-Module (Join-Path $PSScriptRoot '../module/InforcerCommunity.psd1') -Force
    function global:New-PsPolicy($Name, $Type, $Data, $Product = 'Intune') {
        [pscustomobject]@{ id = [guid]::NewGuid().Guid; displayName = $Name; inforcerPolicyTypeName = $Type; product = $Product; primaryGroup = 'Area'; policyData = $(if ($null -ne $Data) { $Data | ConvertTo-Json -Depth 50 | ConvertFrom-Json -Depth 50 }) }
    }
    function global:New-PsCatalog($Name, $Settings, $Platform = 'windows10') {
        New-PsPolicy $Name 'Intune Configuration Policies' @{ platforms = $Platform; settings = @($Settings | ForEach-Object { @{ settingInstance = $_ } }) }
    }
    function global:New-PsSimple($Id, $Value) { @{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationSimpleSettingInstance'; settingDefinitionId = $Id; simpleSettingValue = @{ value = $Value } } }
    function global:New-PsGroup($Id, $Items) { @{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationGroupSettingCollectionInstance'; settingDefinitionId = $Id; groupSettingCollectionValue = @($Items | ForEach-Object { @{ children = @($_) } }) } }
    function global:Invoke-PsCompare($Old, $New) {
        & (Get-Module InforcerCommunity) { param($o, $n) Compare-InforcerPolicySettings -Source @{ Policies = @($o); TenantId = 'old' } -Destination @{ Policies = @($n); TenantId = 'new' } } $Old $New
    }
}

AfterAll { foreach ($f in 'New-PsPolicy', 'New-PsCatalog', 'New-PsSimple', 'New-PsGroup', 'Invoke-PsCompare') { Remove-Item "function:global:$f" -ErrorAction SilentlyContinue } }

Describe 'Compare-InforcerPolicySettings' {
    It 'finds a setting under another policy name, and splits one policy over several' {
        $r = Invoke-PsCompare (New-PsCatalog 'Old' @((New-PsSimple 'a' 1), (New-PsSimple 'b' 2), (New-PsSimple 'c' 3))) @((New-PsCatalog 'New 1' (New-PsSimple 'a' 1)), (New-PsCatalog 'New 2' @((New-PsSimple 'b' 9), (New-PsSimple 'd' 4))))
        $r.counts.same | Should -Be 1; $r.counts.different | Should -Be 1; $r.counts.onlyInOld | Should -Be 1; $r.counts.newSettings | Should -Be 1
        $r.different[0].old[0].value | Should -Be '2'; $r.different[0].new[0].value | Should -Be '9'
        $r.policyMap[0].newPolicies.policy | Should -Be @('New 1', 'New 2')
        $r.complete | Should -BeTrue
    }
    It 'reports a setting with several values on the new side as different, never as same' {
        $r = Invoke-PsCompare (New-PsCatalog 'Old' (New-PsSimple 'a' 1)) @((New-PsCatalog 'N1' (New-PsSimple 'a' 1)), (New-PsCatalog 'N2' (New-PsSimple 'a' 2)))
        $r.counts.different | Should -Be 1; $r.different[0].note | Should -Match 'the new side'
    }
    It 'does not match a macOS setting with an iOS setting' {
        (Invoke-PsCompare (New-PsCatalog 'O' (New-PsSimple 'a' 1) 'macOS') (New-PsCatalog 'N' (New-PsSimple 'a' 1) 'iOS')).counts.onlyInOld | Should -Be 1
    }
    It 'compares GUID values and settings that are not in the catalog' {
        (Invoke-PsCompare (New-PsCatalog 'O' (New-PsSimple 'unknown_id' '00000000-0000-0000-0000-000000000001')) (New-PsCatalog 'N' (New-PsSimple 'unknown_id' '00000000-0000-0000-0000-000000000002'))).counts.different | Should -Be 1
    }
    It 'matches firewall rules on name, not on position' {
        $x = @((New-PsSimple 'rule_name' 'X'), (New-PsSimple 'rule_port' 1)); $y = @((New-PsSimple 'rule_name' 'Y'), (New-PsSimple 'rule_port' 2)); $y3 = @((New-PsSimple 'rule_name' 'Y'), (New-PsSimple 'rule_port' 3))
        $old = New-PsCatalog 'O' (New-PsGroup 'rule' @($x, $y)); $old.policyData.settings[0].settingInstance.groupSettingCollectionValue.Count | Should -BeGreaterThan 1
        $two = { param($a, $b) @{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationGroupSettingCollectionInstance'; settingDefinitionId = 'rule'; groupSettingCollectionValue = @(@{ children = $a }, @{ children = $b }) } }
        $r = Invoke-PsCompare (New-PsCatalog 'O' (& $two $x $y)) (New-PsCatalog 'N' (& $two $y3 $x))
        $r.counts.same | Should -Be 3; $r.counts.different | Should -Be 1; $r.different[0].id | Should -Match '\[Y\]'
    }
    It 'matches custom OMA-URI settings on the URI' {
        $oma = { param($n, $u, $v) @{ '@odata.type' = '#microsoft.graph.windows10CustomConfiguration'; omaSettings = @(@{ displayName = $n; omaUri = $u; value = $v }) } }
        $r = Invoke-PsCompare (New-PsPolicy 'O' 'Device Configuration Policy' (& $oma 'Name' './Vendor/A' 1)) @((New-PsPolicy 'N' 'Device Configuration Policy' (& $oma 'Other name' './Vendor/A' 1)), (New-PsPolicy 'N2' 'Device Configuration Policy' (& $oma 'Name' './Vendor/B' 1)))
        $r.counts.same | Should -Be 1; $r.counts.newSettings | Should -Be 1
    }
    It 'pairs renamed Conditional Access policies and marks the users as not comparable' {
        $ca = { param($s, $c) @{ state = $s; conditions = @{ applications = @{ includeApplications = @('All') }; clientAppTypes = $c; users = @() }; grantControls = @{ operator = 'OR'; builtInControls = @('block') } } }
        $r = Invoke-PsCompare @((New-PsPolicy 'CIS - CA03 - Block Legacy Authentication [L1]' 'Conditional Access Policy' (& $ca 'enabled' @('other', 'exchangeActiveSync')) 'Entra')) @((New-PsPolicy 'Core - Block - Legacy Authentication' 'Conditional Access Policy' (& $ca 'enabled' @('exchangeActiveSync', 'other')) 'Entra'))
        $r.policyMap[0].similarity | Should -Be 1; $r.counts.different | Should -Be 0
        $r.notComparable[0].setting | Should -Be 'conditions.users'
    }
    It 'does not pair Conditional Access policies for different people just because the rest is equal' {
        $ca = { param($c) @{ state = 'enabled'; conditions = @{ applications = @{ includeApplications = @('All') }; users = @() }; grantControls = @{ operator = 'OR'; builtInControls = @($c) } } }
        $new = @((New-PsPolicy 'Core - Allow - MFA for B2B Guests' 'Conditional Access Policy' (& $ca 'mfa') 'Entra'), (New-PsPolicy 'Core - Allow - MFA for Admins' 'Conditional Access Policy' (& $ca 'block') 'Entra'))
        $r = Invoke-PsCompare (New-PsPolicy 'CIS - CA01 - MFA for All Admins [L1]' 'Conditional Access Policy' (& $ca 'mfa') 'Entra') $new
        $r.policyMap[0].newPolicies.policy | Should -Be 'Core - Allow - MFA for Admins'
        $r = Invoke-PsCompare (New-PsPolicy 'CA12 - Block Medium Risk Sign-Ins' 'Conditional Access Policy' (& $ca 'mfa') 'Entra') $new[0]
        $r.withoutCounterpart[0].policy | Should -Match 'Medium Risk'; $r.withoutCounterpart[0].candidates | Should -BeNullOrEmpty
        $r.newPolicies[0].settings['state'] | Should -Be 'enabled'
    }
    It 'flags example addresses, text that only differs in form, and shortens long lists' {
        $r = Invoke-PsCompare (New-PsCatalog 'O' @((New-PsSimple 'mail' 'admin@fabrikam.test'), (New-PsSimple 'path' '%SystemRoot%\A.log'))) (New-PsCatalog 'N' @((New-PsSimple 'mail' 'user@domain.com'), (New-PsSimple 'path' '%systemroot%\a.log')))
        ($r.different | Where-Object id -eq 'mail').note | Should -Match 'example'; ($r.different | Where-Object id -eq 'path').note | Should -Match 'capitals'
        $r.placeholders.side | Should -Be @('old', 'new')
        $r.placeholders[1].value | Should -Be 'user@domain.com'
        $r = Invoke-PsCompare (New-PsPolicy 'O' 'SharePoint' @{ types = @(1..12 | ForEach-Object { "t$_" }) } 'SharePoint') (New-PsPolicy 'N' 'SharePoint' @{ types = @(2..13 | ForEach-Object { "t$_" }) } 'SharePoint')
        $r.different[0].removedItems | Should -Be 't1'; $r.different[0].addedItems | Should -Be 't13'
    }
    It 'lists a policy without a counterpart once, and still counts every setting' {
        $r = Invoke-PsCompare (New-PsPolicy 'Script' 'Intune Script (Windows)' @{ scriptContent = 'secret text'; runAsAccount = 'system' }) (New-PsCatalog 'N' (New-PsSimple 'a' 1))
        $r.withoutCounterpart.Count | Should -Be 1; $r.counts.onlyInOld | Should -Be 2; $r.countsPerProduct.Intune.onlyInOld | Should -Be 2
        $r | ConvertTo-Json -Depth 50 | Should -Not -Match 'secret text'
    }
    It 'treats an unset compliance check as not configured' {
        $r = Invoke-PsCompare (New-PsPolicy 'O' 'Device Compliance Policy' @{ '@odata.type' = '#microsoft.graph.windows10CompliancePolicy'; bitLockerEnabled = $true; tpmRequired = $true }) @((New-PsPolicy 'N1' 'Device Compliance Policy' @{ '@odata.type' = '#microsoft.graph.windows10CompliancePolicy'; bitLockerEnabled = $true; tpmRequired = $false }), (New-PsPolicy 'N2' 'Device Compliance Policy' @{ '@odata.type' = '#microsoft.graph.windows10CompliancePolicy'; bitLockerEnabled = $false; tpmRequired = $true }))
        $r.counts.same | Should -Be 2; $r.counts.different | Should -Be 0
    }
    It 'says a collection in another order is different' {
        $c = { param($v) @{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationSimpleSettingCollectionInstance'; settingDefinitionId = 'ciphers'; simpleSettingCollectionValue = @($v | ForEach-Object { @{ value = $_ } }) } }
        (Invoke-PsCompare (New-PsCatalog 'O' (& $c @('x', 'y'))) (New-PsCatalog 'N' (& $c @('y', 'x')))).different[0].note | Should -Match 'another order'
    }
    It 'is INCOMPLETE when a policy has no settings or a side is empty, and a secret is not comparable' {
        $r = Invoke-PsCompare @((New-PsPolicy 'Gone' 'Azure AD' $null 'Entra')) @()
        $r.complete | Should -BeFalse; "$($r.incompleteReasons)" | Should -Match 'Gone'; $r.counts.same | Should -Be 0
        $s = New-PsSimple 'pw' 'token'; $s.simpleSettingValue['@odata.type'] = '#microsoft.graph.deviceManagementConfigurationSecretSettingValue'
        (Invoke-PsCompare (New-PsCatalog 'O' $s) (New-PsCatalog 'N' $s)).counts.notComparable | Should -Be 1
    }
    It 'gives only same against itself, and mirrors when the sides swap' {
        $a = @((New-PsCatalog 'A' @((New-PsSimple 'a' 1), (New-PsSimple 'b' 2))), (New-PsCatalog 'A2' (New-PsSimple 'a' 5))); $b = New-PsCatalog 'B' @((New-PsSimple 'b' 3), (New-PsSimple 'c' 1))
        $self = (Invoke-PsCompare $a $a).counts; $self.same | Should -Be $self.settingsInOld
        $x = (Invoke-PsCompare $a $b).counts; $y = (Invoke-PsCompare $b $a).counts
        $x.different | Should -Be $y.different; $x.onlyInOld | Should -Be $y.newSettings; $x.newSettings | Should -Be $y.onlyInOld
    }
    It 'names what the new side needs' {
        $r = Invoke-PsCompare (New-PsCatalog 'O' (New-PsSimple 'a' 1)) (New-PsPolicy 'CA' 'Conditional Access Policy' @{ conditions = @{ locations = @{ includeLocations = @('00000000-0000-0000-0000-00000000000a') } }; grantControls = @{ builtInControls = @('compliantDevice') } } 'Entra')
        @($r.dependencies.kind) | Should -Contain 'Named location'
        @($r.dependencies.kind) | Should -Contain 'Compliance policy for every targeted platform'
    }
}

Describe 'Compare-InforcerPolicySettings: no wrong "same"' -Tag 'Block1' {
    BeforeAll {
        function global:New-PsList($Id, $Values) { @{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationSimpleSettingCollectionInstance'; settingDefinitionId = $Id; simpleSettingCollectionValue = @($Values | ForEach-Object { @{ value = $_ } }) } }
        function global:New-PsAccess($Name, $Users, $Location) { New-PsPolicy $Name 'Conditional Access Policy' @{ state = 'enabled'; conditions = @{ users = $Users; applications = @{ includeApplications = @('All') }; locations = @{ excludeLocations = @($Location | Where-Object { $_ }) } }; grantControls = @{ operator = 'OR'; builtInControls = @('mfa') } } 'Entra' }
        function global:Get-PsRecord($Old, $New) { & (Get-Module InforcerCommunity) { param($o, $n) $c = Compare-InforcerPolicySettings -Source @{ Policies = @($o); TenantId = '30000000-0000-0000-0000-000000000001' } -Destination @{ Policies = @($n); TenantId = '30000000-0000-0000-0000-000000000002' } -IncludeDetail; Get-InforcerComparisonRecord -Comparison $c } $Old $New }
    }
    AfterAll { foreach ($f in 'New-PsList', 'New-PsAccess', 'Get-PsRecord') { Remove-Item "function:global:$f" -ErrorAction SilentlyContinue } }

    It 'shows the long list of the policy it names, not that of another policy' {
        $mam = { param($n, $prefix) New-PsPolicy $n 'Managed App Policies' @{ apps = @(1..12 | ForEach-Object { "$prefix$_" }); pin = $n } }
        $r = @(Get-PsRecord @((& $mam 'Finance phones' 'a'), (& $mam 'Kiosk tablets' 'b')) @((& $mam 'Finance phones' 'c'), (& $mam 'Kiosk tablets' 'd')) | Where-Object Name -EQ 'apps')
        $r.Count | Should -Be 2
        ($r | Where-Object { $_.NewPolicies -contains 'Finance phones' }).New | Should -BeLike '`[c1, *'; ($r | Where-Object { $_.NewPolicies -contains 'Kiosk tablets' }).New | Should -BeLike '`[d1, *'
    }
    It 'sees a difference between <Case>' -ForEach @(
        @{ Case = 'the values 1 and 2, and 12'; Old = @('1', '2'); New = @('12') }
        @{ Case = 'text with and without an invisible character'; Old = @('evil.com'); New = @("ev$([char]0x200B)il.com") }
        @{ Case = 'the same words in another order'; Old = @('allow alice deny bob'); New = @('allow bob deny alice') }
        @{ Case = 'device filters with the values swapped'; Old = @('a -eq "x" -and b -eq "y"'); New = @('a -eq "y" -and b -eq "x"') }
    ) {
        $side = { param($values) $i = 0; foreach ($v in $values) { $i++; New-PsCatalog "P$i" (New-PsSimple 'x' $v) } }
        $r = @(Get-PsRecord @(& $side $Old) @(& $side $New)); @($r | Where-Object Kind -EQ 'real').Count | Should -Be 1
    }
    It 'counts <Case> as the same, and says that the form differs' -ForEach @(
        @{ Case = 'capitals'; Old = '%SystemRoot%\A.log'; New = '%systemroot%\a.log' }
        @{ Case = 'pairs in another order'; Old = 'RequireIntegrity=1,RequirePrivacy=0'; New = 'RequirePrivacy=0, RequireIntegrity=1' }
    ) {
        $r = @(Get-PsRecord (New-PsCatalog 'A' (New-PsSimple 'x' $Old)) (New-PsCatalog 'A' (New-PsSimple 'x' $New))); $r[0].Why | Should -Be 'form'; $r[0].Form | Should -BeLike 'Same *'
    }
    It 'lets the order of a list count, except where Windows ignores it' {
        $kind = { param($id) @(Get-PsRecord (New-PsCatalog 'A' (New-PsList $id @('x', 'y'))) (New-PsCatalog 'A' (New-PsList $id @('y', 'x'))))[0].Kind }
        & $kind 'device_vendor_msft_policy_config_cryptography_ciphersuites' | Should -Be 'real'; & $kind 'interactivelogon_messagetext' | Should -Be 'real'
        & $kind 'device_vendor_msft_policy_config_userrights_shutdownthesystem' | Should -Be 'cosmetic'
    }
    It 'keeps list items with separators, brackets and backslashes apart' {
        foreach ($pair in @(@('a', 'b'), @('a, b')), @(@('a]', 'b'), @('a', ']b')), @(@('a\', 'b'), @('a\, b')), @(@('{x=1}'), @('{x=1', '}'))) {
            (Invoke-PsCompare (New-PsCatalog 'A' (New-PsList 'x' $pair[0])) (New-PsCatalog 'A' (New-PsList 'x' $pair[1]))).counts.different | Should -Be 1 -Because "$($pair[0] -join '|') is not $($pair[1] -join '|')"
        }
    }
    It 'reads every list back exactly as it was' {
        & (Get-Module InforcerCommunity) {
            foreach ($list in @('a', 'b'), @('a, b', 'c; d'), @('C:\Temp\', '\\srv\[x]'), @('(<![CDATA[]]>)', 'a,'), @('{d48179be}', '\', '\\[')) {
                $text = Get-InforcerCanonicalValue ([pscustomobject]@{ k = $list }); $at = [ref]0; $back = ConvertFrom-InforcerCanonicalValue $text $at ''
                $at.Value | Should -Be $text.Length; (@($back['k']) -join "`n") | Should -BeExactly (@($list | Sort-Object -CaseSensitive) -join "`n")
            }
        }
    }
    It 'does not merge two firewall rules with the same name' {
        $two = { param($a, $b) @{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationGroupSettingCollectionInstance'; settingDefinitionId = 'rule'; groupSettingCollectionValue = @(foreach ($x in $a, $b) { @{ children = @((New-PsSimple 'rule_name' $x[0]), (New-PsSimple 'rule_action' $x[1]), (New-PsSimple 'rule_port' $x[2])) } }) } }
        $r = Invoke-PsCompare (New-PsCatalog 'FW' (& $two @('R', 'allow', '443') @('r', 'block', '3389'))) (New-PsCatalog 'FW' (& $two @('R', 'block', '443') @('r', 'allow', '3389')))
        $r.counts.same | Should -Be 0; $r.counts.onlyInOld | Should -Be 2; $r.counts.newSettings | Should -Be 2
    }
    It 'does not take one name for another: <Case>' -ForEach @(
        @{ Case = 'punctuation'; A = 'Office; [HQ]'; B = 'Office HQ'; TypeA = 'Conditional Access Named Location'; TypeB = 'Conditional Access Named Location' }
        @{ Case = 'another kind of object'; A = 'HQ'; B = 'HQ'; TypeA = 'Conditional Access Named Location'; TypeB = 'Purview Sensitivity Label' }
    ) {
        $a = New-PsPolicy $A $TypeA @{ v = 1 } 'Entra'; $b = New-PsPolicy $B $TypeB @{ v = 1 } 'Entra'
        $r = Invoke-PsCompare @((New-PsAccess 'CA' @() $a.id), $a) @((New-PsAccess 'CA' @() $b.id), $b)
        @($r.different.setting) | Should -Contain 'conditions.locations.excludeLocations'
    }
    It 'does not take a policy named "ID of this tenant" for the tenant' {
        $t1 = '30000000-0000-0000-0000-000000000001'; $fake = New-PsPolicy 'ID of this tenant' 'Purview Sensitivity Label' @{ v = 1 }
        @(Get-PsRecord (New-PsCatalog 'A' (New-PsSimple 'x' $t1)) @((New-PsCatalog 'A' (New-PsSimple 'x' $fake.id)), $fake) | Where-Object Id -EQ 'x')[0].Kind | Should -Be 'real'
    }
    It 'reports rules that run in another order, and not rules that only have another number' {
        $rule = { param($n, $p) New-PsPolicy $n 'Mail Flow Rules' @{ action = $n; from = "x$n"; priority = $p } 'Exchange' }
        $old = @((& $rule 'Block spoofing' 0), (& $rule 'Add disclaimer' 1), (& $rule 'Journal archive' 2))
        (Invoke-PsCompare $old @((& $rule 'Block spoofing' 3), (& $rule 'Add disclaimer' 5), (& $rule 'Journal archive' 9))).counts.different | Should -Be 0
        $r = Invoke-PsCompare $old @((& $rule 'Block spoofing' 1), (& $rule 'Add disclaimer' 0), (& $rule 'Journal archive' 2))
        $r.counts.different | Should -Be 2; $r.different.setting | Select-Object -Unique | Should -Be 'priority'
        $r.different[0].old[0].value | Should -Be 'Place 1 of 3 (priority 0)'; $r.different[0].new[0].value | Should -Be 'Place 2 of 3 (priority 1)'
    }
    It 'does not compare the users of a policy when only one side has them' {
        $live = New-PsAccess 'Require MFA' @{ includeUsers = @('All'); excludeGroups = @('20000000-0000-0000-0000-000000000001') }; $stored = New-PsAccess 'Require MFA' @()
        foreach ($pair in @($live, $stored), @($stored, $live)) {
            $r = Invoke-PsCompare $pair[0] $pair[1]
            $r.counts.notComparable | Should -Be 1; $r.counts.onlyInOld | Should -Be 0; $r.counts.different | Should -Be 0; $r.counts.newSettings | Should -Be 0
            $r.notComparable[0].values['conditions.users.includeUsers'] | Should -Be '[All]'
        }
        (Invoke-PsCompare (New-PsAccess 'Require MFA' @{ includeUsers = @('All') }) $stored).counts.notComparable | Should -Be 1 -Because 'one property is a list of one'
        @($r.dependencies.kind) | Should -Contain 'Group' -Because 'the new side still needs that group'
        foreach ($p in $live, $stored) { $p.primaryGroup = 'Conditional Access'; $p | Add-Member -NotePropertyName secondaryGroup -NotePropertyValue 'Policies' }
        $page = & (Get-Module InforcerCommunity) { param($o, $n) ConvertTo-InforcerComparisonPage -Comparison (Compare-InforcerPolicySettings -Source @{ Policies = @($o) } -Destination @{ Policies = @($n) } -IncludeDetail) } $live $stored
        $page.t[0].unknown | Should -BeTrue; @($page.t[0].topics).Count | Should -Be 1; $page.t[0].topics[0].t | Should -Be 'MFA for all users'; $page.t[0].topics[0].st | Should -Be 's'
        $page.t[0].topics[0].o[0].l[0][0] | Should -Be 'Users'; $page.t[0].topics[0].o[0].l[0][1][0][1] | Should -Be 0
    }
    It 'shows a value next to "not configured"' {
        $p = { param($n, $v) New-PsPolicy $n 'Device Configuration Policy' @{ '@odata.type' = '#microsoft.graph.iosGeneralDeviceConfiguration'; mode = $v } }
        (Get-PsRecord @((& $p 'A' 'notConfigured'), (& $p 'B' 'required')) @()).Kind | Should -Be 'real'
        (Get-PsRecord (& $p 'A' 'notConfigured') (& $p 'A' 'block')).Kind | Should -Be 'real'
        (Get-PsRecord (& $p 'A' 'notConfigured') @()).Kind | Should -Be 'cosmetic'
    }
}

Describe 'Compare-InforcerPolicySettings: every kind of setting is read' -Tag 'Gaps' {
    BeforeAll {
        function global:New-PsRaw($Type, $Id, $More) { @{ '@odata.type' = "#microsoft.graph.deviceManagementConfiguration$Type"; settingDefinitionId = $Id } + $More }
        function global:Get-PsCount($Old, $New) { (Invoke-PsCompare (New-PsCatalog 'A' $Old) (New-PsCatalog 'A' $New)).counts }
        function global:Get-PsPage($Old, $New) { & (Get-Module InforcerCommunity) { param($o, $n) ConvertTo-InforcerComparisonPage -Comparison (Compare-InforcerPolicySettings -Source @{ Policies = @($o) } -Destination @{ Policies = @($n) } -IncludeDetail) } $Old $New }
    }
    AfterAll { foreach ($f in 'New-PsRaw', 'Get-PsCount', 'Get-PsPage') { Remove-Item "function:global:$f" -ErrorAction SilentlyContinue } }

    It 'a type it does not know is not comparable' { (Get-PsCount (New-PsRaw 'NewThingInstance' 'x' @{}) (New-PsRaw 'NewThingInstance' 'x' @{})).notComparable | Should -Be 1 }
    It 'a list of choices' {
        $c = { param($v) New-PsRaw 'ChoiceSettingCollectionInstance' 'x' @{ choiceSettingCollectionValue = @($v | ForEach-Object { @{ value = $_ } }) } }
        (Get-PsCount (& $c @('a', 'b')) (& $c @('b', 'a'))).same | Should -Be 1; (Get-PsCount (& $c @('a', 'b')) (& $c @('a', 'c'))).different | Should -Be 1
    }
    It 'a setting under a choice, and in a group' {
        $c = { param($v) New-PsRaw 'ChoiceSettingInstance' 'x' @{ choiceSettingValue = @{ value = 'x_1'; children = @((New-PsSimple 'x_child' $v)) } } }; $r = Get-PsCount (& $c 1) (& $c 2); $r.same | Should -Be 1; $r.different | Should -Be 1
        $g = { param($v) New-PsRaw 'GroupSettingInstance' 'x' @{ groupSettingValue = @{ children = @((New-PsSimple 'x_child' $v)) } } }; (Get-PsCount (& $g 1) (& $g 2)).different | Should -Be 1
    }
    It 'items without a name' {
        $g = { param($v) New-PsRaw 'GroupSettingCollectionInstance' 'x' @{ groupSettingCollectionValue = @($v | ForEach-Object { @{ children = @((New-PsSimple 'x_port' $_)) } }) } }
        $r = Get-PsCount (& $g @(1, 2)) (& $g @(2, 3)); $r.same | Should -Be 1; $r.onlyInOld | Should -Be 1; $r.newSettings | Should -Be 1
    }
    It 'compares custom compliance rules with the same name as text' {
        $p = { param($a, $b) New-PsPolicy 'C' 'Device Compliance Policy' @{ '@odata.type' = '#microsoft.graph.windows10CompliancePolicy'; rulesContent = (@{ Rules = @(@{ SettingName = 'Bios'; Operand = $a }, @{ SettingName = 'Bios'; Operand = $b }) } | ConvertTo-Json -Depth 9) } }
        $r = Invoke-PsCompare (& $p 1 2) (& $p 2 1); $r.counts.different | Should -Be 1; $r.different[0].setting | Should -Be 'rulesContent'
    }
    It 'pairs a policy with its own ID before one with the same content' {
        $old = New-PsPolicy 'Rule one' 'Mail Flow Rules' @{ a = 1; b = 1 } 'Exchange'; $twin = New-PsPolicy 'Rule one' 'Mail Flow Rules' @{ a = 1; b = 1 } 'Exchange'
        $self = New-PsPolicy 'Renamed' 'Mail Flow Rules' @{ a = 9; b = 9 } 'Exchange'; $self.id = $old.id
        (Invoke-PsCompare $old @($twin, $self)).policyMap[0].newPolicies[0].policy | Should -Be 'Renamed'
    }
    It 'compares an extra Teams meeting policy with the general one' {
        $t = { param($n, $v) New-PsPolicy $n 'Teams Meeting Policies' @{ AllowRecording = $v; Mode = 'x' } 'Teams' }
        $old = @((& $t 'Global' 'on'), (& $t 'Zebra boardroom' 'off')); $page = Get-PsPage $old (& $t 'Global' 'on')
        $r = @($page.records | Where-Object { $_.OldPolicies -contains 'Zebra boardroom' }); ($r | Where-Object Name -EQ 'AllowRecording').Kind | Should -Be 'real'; ($r | Where-Object Name -EQ 'Mode').Why | Should -Be 'general'
    }
    It 'shows a mail rule that is not disabled, and hides an unset one' {
        $r = (Get-PsPage (New-PsPolicy 'R' 'Mail Flow Rules' @{ disabled = $false; quarantine = $false } 'Exchange') @()).records
        ($r | Where-Object Name -EQ 'disabled').Kind | Should -Be 'real'; ($r | Where-Object Name -EQ 'quarantine').Why | Should -Be 'unset'
    }
    It 'never hides a changed value, also of a property that only describes' {
        $page = Get-PsPage (New-PsPolicy 'R' 'Mail Flow Rules' @{ a = 1; comment = 'x' } 'Exchange') (New-PsPolicy 'R' 'Mail Flow Rules' @{ a = 1; comment = 'y' } 'Exchange'); $page.counts.ch | Should -Be 1; $page.hidden | Should -Be 0
    }
    It 'shows a difference in every product' {
        foreach ($type in 'SharePoint', 'Azure AD', 'Teams Tenant Federation Configuration') { (Get-PsPage (New-PsPolicy 'S' $type @{ a = 1 } 'P') (New-PsPolicy 'S' $type @{ a = 2 } 'P')).counts.ch | Should -Be 1 -Because $type }
    }
    It 'says so when the same setting sits in another policy' { (Get-PsPage (New-PsCatalog 'A' (New-PsSimple 'x' 1)) (New-PsCatalog 'B' (New-PsSimple 'x' 1))).records[0].Why | Should -Be 'policy' }
    It 'counts a setting for the device and the user once' {
        $p = Get-PsPage (New-PsCatalog 'A' @((New-PsSimple 'device_vendor_msft_x' 1), (New-PsSimple 'user_vendor_msft_x' 1))) (New-PsCatalog 'A' (New-PsSimple 'device_vendor_msft_x' 1)); $p.counts.s | Should -Be 1; $p.counts.o | Should -Be 0
    }
    It 'keeps what a paired policy outside the baseline sets besides' {
        $new = New-PsPolicy 'Rule' 'Mail Flow Rules' @{ a = 1; b = 1; extra = 1 } 'Exchange'
        $c = & (Get-Module InforcerCommunity) { param($o, $n) Compare-InforcerPolicySettings -Source @{ Policies = @($o) } -Destination @{ Policies = @($n); ScopeIds = [System.Collections.Generic.HashSet[string]]::new() } -IncludeDetail } (New-PsPolicy 'Rule' 'Mail Flow Rules' @{ a = 1; b = 1 } 'Exchange') $new
        @($c.detail.added.Path) | Should -Be 'extra'; $c.detail.outOfScope | Should -Be 0
    }
}
