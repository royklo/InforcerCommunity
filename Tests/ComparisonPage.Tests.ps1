# ComparisonPage.Tests.ps1
# The comparison page: records, rows, Conditional Access topics and the HTML around them.
# The main risk is a difference that is left out or called equal. Fixtures are made up; no network calls.

BeforeAll {
    Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
    Import-Module (Join-Path $PSScriptRoot '../module/InforcerCommunity.psd1') -Force
    function global:New-CpPolicy($Name, $Type, $Data, $Product = 'Intune', $Primary = 'Windows', $Secondary = 'Settings Catalog') {
        [pscustomobject]@{ id = [guid]::NewGuid().Guid; displayName = $Name; inforcerPolicyTypeName = $Type; product = $Product; primaryGroup = $Primary; secondaryGroup = $Secondary; policyData = ($Data | ConvertTo-Json -Depth 50 | ConvertFrom-Json -Depth 50) }
    }
    function global:New-CpCatalog($Name, [System.Collections.IDictionary]$Settings) {
        New-CpPolicy $Name 'Intune Configuration Policies' @{ platforms = 'windows10'; settings = @($Settings.GetEnumerator() | ForEach-Object { @{ settingInstance = @{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationSimpleSettingInstance'; settingDefinitionId = $_.Key; simpleSettingValue = @{ value = $_.Value } } } }) }
    }
    function global:New-CpAccess($Name, $Data) { New-CpPolicy $Name 'Conditional Access Policy' (@{ state = 'enabled' } + $Data) 'Entra' 'Conditional Access' 'Policies' }
    function global:Get-CpPage($Old, $New) {
        & (Get-Module InforcerCommunity) {
            param($o, $n)
            $script:InforcerSettingsCatalog = @{
                'device_vendor_msft_policy_config_store_off_2' = @{ DisplayName = 'Turn off the Store'; Description = 'Denies access to the Store application on this computer.'; Options = @{}; CategoryName = 'Windows Components > Store' }
                'user_vendor_msft_policy_config_store_off_1'   = @{ DisplayName = 'Turn off the Store (User)'; Description = ''; Options = @{}; CategoryName = 'Windows Components > Store' }
                'device_vendor_msft_defender_scan'             = @{ DisplayName = 'Scan'; Description = ''; Options = @{}; CategoryName = 'Defender' }
            }
            ConvertTo-InforcerComparisonPage -Comparison (Compare-InforcerPolicySettings -Source @{ Policies = @($o); TenantId = 'old' } -Destination @{ Policies = @($n); TenantId = 'new' } -IncludeDetail) -SourceLabel 'the old side' -DestinationLabel 'the new side'
        } $Old $New
    }
    function global:Get-CpRow($Page) { @($Page.t | ForEach-Object { $_.g } | ForEach-Object { $_.rows }) }
}

AfterAll { foreach ($f in 'New-CpPolicy', 'New-CpCatalog', 'New-CpAccess', 'Get-CpPage', 'Get-CpRow') { Remove-Item "function:global:$f" -ErrorAction SilentlyContinue }; Remove-Module InforcerCommunity -ErrorAction SilentlyContinue }

Describe 'ConvertTo-InforcerComparisonPage' {
    It 'shows every difference once, whatever the policies are called' {
        $page = Get-CpPage (New-CpCatalog 'Old' ([ordered]@{ a_one = 1; a_two = 2; a_gone = 3 })) @((New-CpCatalog 'New 1' ([ordered]@{ a_one = 9 })), (New-CpCatalog 'New 2' ([ordered]@{ a_two = 2; a_extra = 4 })))
        $rows = Get-CpRow $page
        @($rows | Where-Object st -CEQ 'ch').Count | Should -Be 1; @($rows | Where-Object st -CEQ 'o').Count | Should -Be 1; @($rows | Where-Object st -CEQ 'n').Count | Should -Be 1; @($rows | Where-Object st -CEQ 's').Count | Should -Be 1
        $changed = $rows | Where-Object st -CEQ 'ch'; $changed.o | Should -Be '1'; $changed.w | Should -Be '9'; $changed.t[0][1] | Should -Be 'Old'; $changed.t[0][2] | Should -Be 'New 1'
    }
    It 'counts the same value for the device and for the user as the same, and says so' {
        $page = Get-CpPage (New-CpCatalog 'Old' ([ordered]@{ 'device_vendor_msft_policy_config_store_off_2' = 'on'; z = 1 })) (New-CpCatalog 'New' ([ordered]@{ 'user_vendor_msft_policy_config_store_off_1' = 'on'; z = 2 }))
        $row = @(Get-CpRow $page | Where-Object n -EQ 'Turn off the Store')
        $row.Count | Should -Be 1; $row[0].st | Should -BeExactly 's'; $row[0].c | Should -Match 'device in the old side.*user in the new side'
    }
    It 'keeps another value for the device and for the user as a difference' {
        $row = @(Get-CpRow (Get-CpPage (New-CpCatalog 'Old' @{ 'device_vendor_msft_policy_config_store_off_2' = 'on' }) (New-CpCatalog 'New' @{ 'user_vendor_msft_policy_config_store_off_1' = 'off' })))
        $row.Count | Should -Be 1; $row[0].st | Should -BeExactly 'ch'; $row[0].o | Should -Be 'on'; $row[0].w | Should -Be 'off'
    }
    It 'compares <Case> with an update ring' -ForEach @(@{ Case = 'another deferral'; Days = 30; State = 'ch' }, @{ Case = 'the same deferral'; Days = 180; State = 's' }) {
        $ring = New-CpPolicy 'Ring' 'Device Configuration Policy' @{ '@odata.type' = '#microsoft.graph.windowsUpdateForBusinessConfiguration'; featureUpdatesDeferralPeriodInDays = $Days; driversExcluded = $true } 'Intune' 'Windows' 'Configuration Profiles'
        $rows = Get-CpRow (Get-CpPage (New-CpCatalog 'Old' @{ 'device_vendor_msft_policy_config_update_deferfeatureupdatesperiodindays' = 180 }) $ring)
        ($rows | Where-Object n -Like 'Feature updates deferral*').st | Should -Be $State
        @($rows | Where-Object { $_.o -and "$($_.o)" -eq '180' -and -not $_.w }).Count | Should -Be 0
    }
    It 'puts a Defender setting under Defender, whichever policy holds it' {
        (Get-CpPage (New-CpCatalog 'Old' @{ 'device_vendor_msft_defender_scan' = 1 }) (New-CpCatalog 'New' @{ other = 1 })).t | Where-Object p -EQ 'Defender' | ForEach-Object { $_.g.rows.n } | Should -Be 'Scan'
    }
    It 'gives the same result on another culture' {
        $culture = [cultureinfo]::CurrentCulture
        try {
            $old = New-CpCatalog 'Old' ([ordered]@{ i_one = 1; I_Two = 2; z = 3 }); $new = New-CpCatalog 'New' ([ordered]@{ i_one = 1.5; Zed = 2 })
            [cultureinfo]::CurrentCulture = 'en-US'; $a = Get-CpPage $old $new | ConvertTo-Json -Depth 20
            [cultureinfo]::CurrentCulture = 'tr-TR'; $b = Get-CpPage $old $new | ConvertTo-Json -Depth 20
            $b | Should -BeExactly $a
        } finally { [cultureinfo]::CurrentCulture = $culture }
    }
}

Describe 'Conditional Access by topic' {
    BeforeAll {
        $all = @{ includeApplications = @('All') }; $strength = { param($m) @{ operator = 'OR'; authenticationStrength = @{ displayName = 'S'; allowedCombinations = @($m) } } }
        $script:page = Get-CpPage @(
            (New-CpAccess 'MFA for all admins' @{ conditions = @{ applications = $all; clientAppTypes = @('all') }; grantControls = (& $strength 'fido2') })
            (New-CpAccess 'Risk' @{ conditions = @{ applications = $all; signInRiskLevels = @('high') }; grantControls = @{ operator = 'OR'; builtInControls = @('block') } })
            (New-CpAccess 'Legacy' @{ conditions = @{ applications = $all; clientAppTypes = @('exchangeActiveSync', 'other') }; grantControls = @{ operator = 'OR'; builtInControls = @('block') } })
        ) @(
            (New-CpAccess 'MFA admins new' @{ conditions = @{ applications = $all; clientAppTypes = @('all') }; grantControls = (& $strength 'fido2', 'password,sms') })
            (New-CpAccess 'Block old ways' @{ conditions = @{ applications = $all; clientAppTypes = @('exchangeActiveSync', 'other') }; grantControls = @{ operator = 'OR'; builtInControls = @('block') } })
            (New-CpAccess 'Something else' @{ conditions = @{ applications = $all; newThing = @{ mode = 'x' } }; grantControls = @{ operator = 'OR'; builtInControls = @('mfa') } })
        )
        $script:topics = ($script:page.t | Where-Object name -EQ 'Conditional Access policies').topics
    }
    It 'gives every policy exactly one topic' {
        @($topics | ForEach-Object { $_.o; $_.w }).Count | Should -Be 6
        $topics.t | Should -Be @('MFA for admins', 'Other MFA policies', 'Risky users and sign-ins', 'Old and unsafe ways to sign in')
        ($topics | Where-Object t -Like 'Old*').st | Should -BeExactly 's'; ($topics | Where-Object t -Like 'Risky*').st | Should -BeExactly 'o'
    }
    It 'says what changed for admins, from the values' {
        $admins = $topics[0]; $admins.a | Should -Be 'Asks for phishing-resistant MFA only.'; $admins.b | Should -Be 'Asks for MFA with a fixed list of 2 methods.'
        $admins.notes[0][0] | Should -Be 'No longer phishing-resistant only'
        $methods = @($admins.w[0].l | Where-Object { $_[0] -eq 'MFA methods' })[0][1]; $methods[0][1] | Should -Be 0; $methods[1][1] | Should -Be 1
    }
    It 'shows a condition it does not know instead of dropping it' {
        ($topics | Where-Object t -EQ 'Other MFA policies').w[0].l | ForEach-Object { $_[0] } | Should -Contain 'New thing mode'
    }
}

Describe 'Scripts and profiles' {
    BeforeAll {
        function global:New-CpScript($Name, $Text, $Property = 'scriptContent') { New-CpPolicy $Name 'Intune Script (Windows)' @{ '@odata.type' = '#microsoft.graph.deviceManagementScript'; runAsAccount = 'system'; $Property = $(if ($Text -is [byte[]]) { [Convert]::ToBase64String($Text) } else { [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Text)) }) } 'Intune' 'Windows' 'Scripts' }
        $script:old = "Write-Host 'one'`r`nWrite-Host 'two'`r`nWrite-Host 'three'"; $script:new = "Write-Host 'one'`r`nWrite-Host '2'`r`nWrite-Host 'three'"
    }
    AfterAll { Remove-Item function:global:New-CpScript -ErrorAction SilentlyContinue }
    It 'shows both versions of a script in full' {
        $page = Get-CpPage (New-CpScript 'Same name' $old) (New-CpScript 'Same name' $new); $row = @(Get-CpRow $page | Where-Object st -CNE 's')
        $row.Count | Should -Be 1; $row[0].st | Should -BeExactly 'ch'; $row[0].o | Should -BeExactly 'PowerShell script, 3 lines'
        $page.text[$row[0].f[0][0]] | Should -BeExactly $old; $page.text[$row[0].f[1][0]] | Should -BeExactly $new
    }
    It 'shows a script that only one side has' {
        $page = Get-CpPage (New-CpCatalog 'A' @{ a = 1 }) (New-CpScript 'New script' "#!/bin/zsh`necho 1"); $row = Get-CpRow $page | Where-Object { $_.f }
        $row.w | Should -BeExactly 'Shell script, 2 lines'; $row.f[0].Count | Should -Be 0; $page.text[$row.f[1][0]] | Should -BeExactly "#!/bin/zsh`necho 1"
    }
    It 'says that a binary file cannot be shown' {
        $page = Get-CpPage (New-CpCatalog 'A' @{ a = 1 }) (New-CpScript 'Signed' ([byte[]](0..255)) 'payload'); $row = Get-CpRow $page | Where-Object n -EQ 'Payload'
        $row.w | Should -Match 'cannot be shown'; $row.Contains('f') | Should -BeFalse; $page.text.Count | Should -Be 0
    }
    It 'keeps the text of a script out of the comparison an AI agent gets' {
        $json = & (Get-Module InforcerCommunity) { param($o, $n) Compare-InforcerPolicySettings -Source @{ Policies = @($o) } -Destination @{ Policies = @($n) } | ConvertTo-Json -Depth 40 } (New-CpScript 'S' $old) (New-CpScript 'S' $new)
        $json | Should -Match 'sha256:'; $json | Should -Not -Match 'Write-Host'; $json | Should -Not -Match ([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($old)).Substring(0, 30))
    }
    It 'marks exactly the lines that differ' -Skip:(-not (Get-Command node -ErrorAction SilentlyContinue)) {
        $html = & (Get-Module InforcerCommunity) { param($p) ConvertTo-InforcerComparisonPageHtml -Page $p -Title 'T' } (Get-CpPage (New-CpScript 'S' $old) (New-CpScript 'S' $new))
        $diff = [regex]::Match($html, '(?s)  function diff\(a, b\) \{.*?\n  \}').Value; $diff | Should -Not -BeNullOrEmpty
        # Random texts: both sides come back whole and in order, unmarked lines are equal, and as many as possible are unmarked.
        $check = $diff + @'

const lcs = (a, b) => { const L = Array.from({ length: a.length + 1 }, () => Array(b.length + 1).fill(0)); for (let i = 1; i <= a.length; i++) for (let j = 1; j <= b.length; j++) L[i][j] = a[i - 1] === b[j - 1] ? L[i - 1][j - 1] + 1 : Math.max(L[i - 1][j], L[i][j - 1]); return L[a.length][b.length]; };
let seed = 7; const rnd = k => (seed = (seed * 1103515245 + 12345) % 2147483648) % k, text = () => Array.from({ length: rnd(9) }, () => 'abc'[rnd(3)]);
for (let t = 0; t < 3000; t++) { const a = text(), b = text(), r = diff(a, b), side = i => r.map(x => x[i]).filter(x => x >= 0).join();
  if (side(0) !== [...a.keys()].join() || side(1) !== [...b.keys()].join() || r.some(x => !x[2] && a[x[0]] !== b[x[1]]) || r.filter(x => !x[2]).length !== lcs(a, b)) { console.log('WRONG', a, b, r); process.exit(1); } }
console.log('GOOD');
'@
        $check | node - | Should -BeExactly 'GOOD'
    }
    It 'colours code without losing or changing a character' -Skip:(-not (Get-Command node -ErrorAction SilentlyContinue)) {
        $html = & (Get-Module InforcerCommunity) { param($p) ConvertTo-InforcerComparisonPageHtml -Page $p -Title 'T' } (Get-CpPage (New-CpScript 'S' $old) (New-CpScript 'S' $new))
        $code = [regex]::Match($html, '(?s)  var LANG = \{.*?\n  function kind.*?\n').Value + [regex]::Match($html, '(?s)  function paint\(ls, lang\) \{.*?\n  \}').Value
        $check = $code + @'

const cases = { ps: ['<# a', 'if #> if ($x -eq "a `" b") { Get-Item $env:Path } # note', '@"', 'no $keyword if', '"@', "[string] 'it''s' foo#bar"], sh: ['#!/bin/bash', 'if [ "$#" -eq 1 ]; then echo "${a}" # c', 'fi', "don't"], xml: ['<?xml version="1.0"?>', '<!-- a', ' b --><key a="b">it is "x"</key>'], json: ['{ "a": "b", "c": [1, true, null] }'], py: ['#!/usr/bin/env python3', 'def f(x): return "a" # c'] };
const cls = (l, w) => paint(cases[l], l).flat().filter(x => x[0] === w).map(x => x[1]).join();
for (const l in cases) { const p = paint(cases[l], l); if (p.length !== cases[l].length || p.some((x, i) => x.map(y => y[0]).join('') !== cases[l][i])) { console.log('LOST', l, JSON.stringify(p)); process.exit(1); } }
const want = [['ps', '<# a', 'kc'], ['ps', 'if #>', 'kc'], ['ps', 'if', 'kk'], ['ps', 'Get-Item', 'kf'], ['ps', '$env:Path', 'kv'], ['ps', 'no $keyword if', 'ks'], ['ps', '[string]', 'kt'], ['ps', '# note', 'kc'], ['sh', '#!/bin/bash', 'kc'], ['sh', '"$#"', 'ks'], ['sh', 'fi', 'kk'], ['xml', '"b"', 'ks'], ['json', '"a"', 'kv'], ['json', '"b"', 'ks'], ['json', 'true', 'kk'], ['py', 'def', 'kk']].filter(x => cls(x[0], x[1]) !== x[2]).map(x => x.concat(cls(x[0], x[1])));
console.log(want.length ? 'WRONG ' + JSON.stringify(want) : 'GOOD');
'@
        $check | node - | Should -BeExactly 'GOOD'
    }
}

Describe 'Readable names and values' {
    It 'reads <Raw> as <Text>' -ForEach @(
        @{ Raw = 'PT8H'; Text = '8 hours' }, @{ Raw = 'true'; Text = 'Yes' }, @{ Raw = 'signInFrequency'; Text = 'Sign in frequency' }, @{ Raw = 'iOS'; Text = 'iOS' }, @{ Raw = 'SharePoint'; Text = 'SharePoint' }
        @{ Raw = '[]'; Text = 'Empty list' }, @{ Raw = ''; Text = '(empty)' }, @{ Raw = 'S-1-5-32-544'; Text = 'Administrators' }, @{ Raw = '[{a=1; b=[x, y]}]'; Text = 'A: 1, B: X; Y' }
    ) {
        & (Get-Module InforcerCommunity) { param($v) Format-InforcerSettingValue -Record @{ Type = 'Azure AD'; Name = 'x'; Id = 'x' } -Values $v } $Raw | Should -BeExactly $Text
    }
    It 'keeps the name an administrator gave to a passkey profile' {
        & (Get-Module InforcerCommunity) { Get-InforcerSettingLabel @{ Type = 'Azure AD'; Name = 'Fido2Config.passkeyProfiles[Finance].attestationEnforcement' } } | Should -BeExactly 'Finance: check the make and model'
    }
}

Describe 'ConvertTo-InforcerComparisonPageHtml' {
    It 'cannot be broken by text in a policy' {
        $evil = '</script><script>alert(1)</script><!--'; $page = Get-CpPage (New-CpCatalog $evil @{ a = $evil }) (New-CpCatalog 'New' @{ a = 1 })
        $html = & (Get-Module InforcerCommunity) { param($p, $t) ConvertTo-InforcerComparisonPageHtml -Page $p -Title $t } $page $evil
        [regex]::Matches($html, '(?i)<script').Count | Should -Be 2; [regex]::Matches($html, '(?i)</script').Count | Should -Be 2; $html | Should -Not -Match '<!--'
        $json = [regex]::Match($html, '(?s)var DATA=(.*?);</script>').Groups[1].Value | ConvertFrom-Json -Depth 100; "$($json.t[0].g[0].rows[0].o)" | Should -BeExactly $evil
    }
    It 'shows unknown as "To be checked", missing as "Not set", what is new in red, and finds a row by its place in Intune' -Tag 'Gaps' -Skip:(-not (Get-Command node -ErrorAction SilentlyContinue)) {
        $html = & (Get-Module InforcerCommunity) { param($p) ConvertTo-InforcerComparisonPageHtml -Page $p -Title 'T' } (Get-CpPage (New-CpCatalog 'A' @{ a = 1 }) (New-CpCatalog 'B' @{ a = 2 }))
        $cell = [regex]::Match($html, '(?s)  function cell\(v, other.*?\n  \}').Value; $want = [regex]::Match($html, '  function want\(r\).*').Value; $text = [regex]::Match($html, 'r\.s = \[.*?toLowerCase\(\);').Value
        foreach ($part in $cell, $want, $text) { $part | Should -Not -BeNullOrEmpty }
        $check = @'
function el(t, c, x) { return { className: c || '', textContent: x || '', kids: [], appendChild: function (k) { this.kids.push(k); } }; }
var only = '', assigned1 = false; function idle() { return false; }
CODE
function is(a, b, w) { if (JSON.stringify(a) !== JSON.stringify(b)) { console.log(w + ': ' + JSON.stringify(a)); process.exit(0); } }
function kinds(c) { return c.kids.map(function (k) { return k.className; }); }
var c = cell(null, ['a'], 'c', true); is([c.className, c.textContent], ['miss', 'To be checked'], 'unknown');
c = cell([], ['a'], 'o', true); is([c.className, c.textContent], ['red', 'Not set'], 'gone'); c = cell([], ['a'], 'n', false); is(c.className, 'miss', 'not in the source');
is(kinds(cell(['b'], ['a'], 'ch', true)), ['vl red'], 'new value'); is(kinds(cell(['a'], ['b'], 'ch', false)), ['vl'], 'old value');
is(kinds(cell(['a', 'b'], ['b', 'c'], 'ch', false)), ['vl red', 'vl'], 'item that goes away'); is(kinds(cell(['a'], ['A'], 's', true)), ['vl'], 'same');
is(['ch', 'o', 'n', 'c', 's'].map(function (x) { return want({ st: x }); }), [true, true, true, true, false], 'default view');
var t = { name: '', p: '' }, r = { n: 'x', c: '', o: [], w: [], t: [], h: 'Windows Components > BitLocker' }; TEXT is(r.s.indexOf('bitlocker') >= 0, true, 'search');
console.log('GOOD');
'@.Replace('CODE', "$cell`n$want").Replace('TEXT', $text)
        $check | node - | Should -BeExactly 'GOOD'
    }
    It 'loads nothing from outside and only advises on a migration' {
        $page = Get-CpPage (New-CpCatalog 'A' @{ a = 1 }) (New-CpCatalog 'B' @{ a = 2 })
        $html = & (Get-Module InforcerCommunity) { param($p) ConvertTo-InforcerComparisonPageHtml -Page $p -Title 'T' -SourceHeading 'Contoso' -DestinationHeading 'Fabrikam' } $page
        $html | Should -Not -Match '<link|src=|@import|url\('; $html | Should -Match '"move":false'; $html | Should -Match '"a":"Contoso"'
    }
}

Describe 'Fixed texts about dates' -Tag 'Block3' {
    BeforeAll {
        $script:getTopic = { param($o, $n)
            $facts = { param($set) foreach ($k in $set.Keys) { @{ Type = 'Conditional Access Policy'; Policy = 'P'; PolicyIndex = 0; Path = $k; Value = $set[$k] } } }
            & (Get-Module InforcerCommunity) { param($a, $b) Get-InforcerConditionalAccessTopic -OldFacts $a -NewFacts $b } @(& $facts $o) @(& $facts $n) }
    }
    It 'says that a policy with an approved app cannot be changed any more' {
        $t = & $script:getTopic @{ 'grantControls.builtInControls' = '[approvedApplication]' } @{ 'grantControls.builtInControls' = '[compliantApplication]' }
        "$($t.notes)" | Should -Match 'read-only since June 30, 2026'
        "$((& $script:getTopic @{ 'grantControls.builtInControls' = '[compliantDevice]' } @{ 'grantControls.builtInControls' = '[compliantApplication]' }).notes)" | Should -Not -Match 'read-only since'
    }
    It 'says that a rule for registering also holds for Windows Hello for Business' {
        "$((& $script:getTopic @{} @{ 'conditions.applications.includeUserActions' = '[urn:user:registersecurityinfo]'; 'grantControls.builtInControls' = '[mfa]' }).notes)" | Should -Match 'Windows Hello for Business and macOS Platform SSO'
    }
}
