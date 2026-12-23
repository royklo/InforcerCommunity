# CompareReport.Tests.ps1
# Compare-InforcerEnvironments from the collected data to the page, the model and the agent file, and what
# Get-InforcerComparisonData adds to that data. Fixtures are made up; no network calls.

BeforeAll {
    Remove-Module -Name 'InforcerCommunity' -ErrorAction SilentlyContinue
    Import-Module (Join-Path $PSScriptRoot '../module/InforcerCommunity.psd1') -Force
    $script:M = Get-Module InforcerCommunity
    $script:T1 = '00000000-1111-0000-0000-000000000001'; $script:T2 = '00000000-1111-0000-0000-000000000002'
    function global:New-CrPolicy($Name, $Type, $Data, $Product = 'Intune', $Primary = 'Windows', $Secondary = 'Settings Catalog', $Id = [guid]::NewGuid().Guid) {
        [pscustomobject]@{ id = $Id; displayName = $Name; inforcerPolicyTypeName = $Type; product = $Product; primaryGroup = $Primary; secondaryGroup = $Secondary; policyData = ($Data | ConvertTo-Json -Depth 50 | ConvertFrom-Json -Depth 50) }
    }
    function global:New-CrCatalog($Name, [System.Collections.IDictionary]$Settings, $Primary = 'Windows', $More = @{}) {
        New-CrPolicy $Name 'Intune Configuration Policies' (@{ platforms = $Primary; settings = @($Settings.GetEnumerator() | ForEach-Object { @{ settingInstance = @{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationSimpleSettingInstance'; settingDefinitionId = $_.Key; simpleSettingValue = @{ value = $_.Value } } } }) } + $More) 'Intune' $Primary
    }
    function global:New-CrAccess($Name, $Users, $More = @{}) { New-CrPolicy $Name 'Conditional Access Policy' @{ state = 'enabled'; conditions = @{ users = $Users; applications = @{ includeApplications = @('All') } } + $More; grantControls = @{ operator = 'OR'; builtInControls = @('mfa') } } 'Entra' 'Conditional Access' 'Policies' }
    function global:New-CrDoc($Name, $Id, $Policies, $More = @{}) { @{ Tenant = [pscustomobject]@{ tenantFriendlyName = $Name; msTenantId = $Id }; TenantId = $Id; Policies = @($Policies); GraphMaps = @{} } + $More }
    # Runs the real command on the given data. $Arguments: extra parameters.
    function global:Invoke-Cr($Old, $New, [hashtable]$Arguments = @{}, $NotRead = @{ Source = @(); Destination = @() }) {
        $global:CrData = @{ SourceName = $Old.Tenant.tenantFriendlyName; DestinationName = $New.Tenant.tenantFriendlyName; SourceBaselineName = $null; DestinationBaselineName = $null; SourceDocData = $Old; DestinationDocData = $New; NotRead = $NotRead }
        Compare-InforcerEnvironments -SourceTenantId 1 -DestinationTenantId 2 @Arguments 3>$null 6>$null
    }
    function global:Get-CrData($File) { [regex]::Match((Get-Content -LiteralPath $File.FullName -Raw), '(?s)var DATA=(.*?);</script>').Groups[1].Value | ConvertFrom-Json -Depth 100 }
    $script:page = @{ OutputPath = Join-Path $TestDrive 'out'; Show = $false }
}

AfterAll {
    foreach ($f in 'New-CrPolicy', 'New-CrCatalog', 'New-CrAccess', 'New-CrDoc', 'Invoke-Cr', 'Get-CrData') { Remove-Item "function:global:$f" -ErrorAction SilentlyContinue }
    Remove-Variable -Name CrData -Scope Global -ErrorAction SilentlyContinue
    Remove-Module InforcerCommunity -ErrorAction SilentlyContinue
}

Describe 'Compare-InforcerEnvironments on collected data' {
    BeforeEach {
        Mock -ModuleName InforcerCommunity Test-InforcerSession { $true }
        Mock -ModuleName InforcerCommunity Import-InforcerSettingsCatalog { }
        Mock -ModuleName InforcerCommunity Get-InforcerComparisonData { $global:CrData }
    }

    It 'the page, the model and the agent file hold the same numbers' {
        $old = New-CrDoc 'Contoso' $T1 @((New-CrCatalog 'A' ([ordered]@{ same = 1; other = 2; gone = 3 })), (New-CrPolicy 'S' 'SharePoint' @{ sharing = 'on' } 'SharePoint' 'All' 'Settings'))
        $new = New-CrDoc 'Fabrikam' $T2 @((New-CrCatalog 'B' ([ordered]@{ same = 1; other = 9; extra = 4; more = 5 })), (New-CrPolicy 'S' 'SharePoint' @{ sharing = 'on' } 'SharePoint' 'All' 'Settings'))
        $model = Invoke-Cr $old $new
        $model.Counters.Matched | Should -Be 2; $model.Counters.Conflicting | Should -Be 1; $model.Counters.SourceOnly | Should -Be 1; $model.Counters.DestOnly | Should -Be 2
        $model.TotalItems | Should -Be 6; $model.AlignmentScore | Should -Be 33.3; $model.Products.Keys | Should -Contain 'SharePoint'
        $row = $model.Products.Intune.Categories['Windows / Settings Catalog'].ComparisonRows | Where-Object Status -EQ 'Conflicting'
        $row.SourcePolicy | Should -Be 'A'; $row.SourceValue | Should -Be '2'; $row.DestPolicy | Should -Be 'B'; $row.DestValue | Should -Be '9'
        $file = Invoke-Cr $old $new (@{ AgentFile = "$TestDrive/agent.json" } + $script:page); $file | Should -BeOfType [System.IO.FileInfo]
        $data = Get-CrData $file; $data.score | Should -Be 33.3; $data.a | Should -Be 'Contoso'; $data.b | Should -Be 'Fabrikam'; $data.move | Should -BeFalse
        $counts = (Get-Content "$TestDrive/agent.json" -Raw | ConvertFrom-Json -Depth 100).counts; $counts.same | Should -Be 2; $counts.different | Should -Be 1; $counts.onlyInOld | Should -Be 1; $counts.newSettings | Should -Be 2
    }
    It 'gives no score when there is nothing to compare, and 100 for the same policies' {
        (Invoke-Cr (New-CrDoc 'A' $T1 @()) (New-CrDoc 'B' $T2 @())).AlignmentScore | Should -BeNullOrEmpty
        $p = New-CrCatalog 'A' @{ a = 1 }; (Invoke-Cr (New-CrDoc 'A' $T1 $p) (New-CrDoc 'B' $T2 $p)).AlignmentScore | Should -Be 100
    }
    It '-ExcludeOS <Os> leaves out the platform or product on both sides, and the page says so' -ForEach @(@{ Os = 'macos'; Left = 'w' }, @{ Os = 'Windows'; Left = 'm' }) {
        $p = @((New-CrCatalog 'Win' @{ w = 1 } 'Windows'), (New-CrCatalog 'Mac' @{ m = 1 } 'macOS')); $q = @((New-CrCatalog 'Win' @{ w = 2 } 'Windows'), (New-CrCatalog 'Mac' @{ m = 2 } 'macOS'))
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 $p) (New-CrDoc 'B' $T2 $q) (@{ ExcludeOS = $Os } + $script:page))
        @($data.t.g.rows).Count | Should -Be 1; $data.t.g.rows.t[0][0] | Should -Be $Left; "$($data.notes)" | Should -Match "Left out: everything for $Os"
        (Invoke-Cr (New-CrDoc 'A' $T1 $p) (New-CrDoc 'B' $T2 $q) @{ ExcludeOS = 'Intune' }).TotalItems | Should -Be 0
    }
    It '-PolicyNameFilter keeps only policies with that text in the name' {
        $p = @((New-CrCatalog 'Core - Lock' @{ a = 1 }), (New-CrCatalog 'Other' @{ b = 1 }))
        (Invoke-Cr (New-CrDoc 'A' $T1 $p) (New-CrDoc 'B' $T2 $p) @{ PolicyNameFilter = 'lock' }).TotalItems | Should -Be 1
    }
    It 'does not call a policy type extra when inforcer could not read it on the other side' {
        $old = New-CrDoc 'Contoso' $T1 (New-CrCatalog 'A' @{ a = 1 }); $new = New-CrDoc 'Fabrikam' $T2 @((New-CrCatalog 'A' @{ a = 1 }), (New-CrPolicy 'PC' 'Cloud PC User Settings' @{ reset = $true }))
        $data = Get-CrData (Invoke-Cr $old $new (@{ AgentFile = "$TestDrive/unread.json" } + $script:page) @{ Source = @('Cloud PC User Settings'); Destination = @() })
        $data.score | Should -Be 100; "$($data.notes)" | Should -Match 'could not read it in Contoso: Cloud PC User Settings'
        (Get-Content "$TestDrive/unread.json" -Raw | ConvertFrom-Json -Depth 100).complete | Should -BeFalse
    }
    It 'treats the own ID of each tenant as the same value, and another ID as different' {
        $old = New-CrDoc 'A' $T1 (New-CrCatalog 'P' ([ordered]@{ own = $T1; foreign = $T1 })); $new = New-CrDoc 'B' $T2 (New-CrCatalog 'P' ([ordered]@{ own = $T2; foreign = '00000000-1111-0000-0000-0000000000ff' }))
        $m = Invoke-Cr $old $new; $m.Counters.Matched | Should -Be 1; $m.Counters.Conflicting | Should -Be 1
    }
    It 'compares Conditional Access users, groups by name when Graph has it, and locations by the name in the data' {
        $g1 = '10000000-0000-0000-0000-0000000000a1'; $g2 = '10000000-0000-0000-0000-0000000000a2'; $l1 = '10000000-0000-0000-0000-0000000000b1'; $l2 = '10000000-0000-0000-0000-0000000000b2'
        $side = { param($n, $t, $g, $l, $maps) $d = New-CrDoc $n $t @((New-CrAccess 'MFA' @{ includeUsers = @('All'); excludeGroups = @($g) } @{ locations = @{ includeLocations = @($l) } }), (New-CrPolicy 'Office, main' 'Conditional Access Named Location' @{ isTrusted = $true } 'Entra' 'Conditional Access' 'Named Locations' $l)); $d.GraphMaps = $maps; $d }
        $m = Invoke-Cr (& $side 'A' $T1 $g1 $l1 @{ GroupNameMap = @{ $g1 = 'Break glass' } }) (& $side 'B' $T2 $g2 $l2 @{ GroupNameMap = @{ $g2 = 'Break glass' } })
        $m.AlignmentScore | Should -Be 100; $m.ManualReview.Count | Should -Be 0
        $m = Invoke-Cr (& $side 'A' $T1 $g1 $l1 @{}) (& $side 'B' $T2 $g2 $l2 @{})
        $m.Counters.Conflicting | Should -Be 1 -Because 'without a name, two IDs are two groups'
    }
    It 'says that the users are not in the data only when they are not' {
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 (New-CrAccess 'MFA' @())) (New-CrDoc 'B' $T2 (New-CrAccess 'MFA' @())) $script:page); $data.t[0].unknown | Should -BeTrue
        $admin = @{ includeRoles = @('62e90394-69f5-4237-9190-012177145e10') }
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 (New-CrAccess 'Plain name' $admin)) (New-CrDoc 'B' $T2 @()) $script:page); $data.t[0].unknown | Should -BeFalse
        $data.t[0].topics[0].t | Should -Be 'MFA for admins' -Because 'the role says so, not the name'; ($data.t[0].topics[0].o[0].l | Where-Object { $_[0] -eq 'Admin roles' })[1][0][0] | Should -Be 'Global Administrator'
    }
    It '-IncludingAssignments shows who a policy is for, without touching the score' {
        $to = { param($type, $group) @{ assignments = @(@{ target = @{ '@odata.type' = "#microsoft.graph.$type"; groupId = $group } }) } }; $g = '10000000-0000-0000-0000-0000000000a1'
        $old = New-CrDoc 'A' $T1 (New-CrCatalog 'P' @{ a = 1 } 'Windows' (& $to 'groupAssignmentTarget' $g)); $old.GraphMaps = @{ GroupNameMap = @{ $g = 'Pilot' } }
        $new = New-CrDoc 'B' $T2 @((New-CrCatalog 'P' @{ a = 1 } 'Windows' (& $to 'allDevicesAssignmentTarget')), (New-CrCatalog 'Q' @{ b = 1 } 'Windows' @{ assignments = @() }))
        $data = Get-CrData (Invoke-Cr $old $new (@{ IncludingAssignments = $true } + $script:page))
        $data.as.Count | Should -Be 2; $data.as[0].o | Should -Be 'Pilot'; $data.as[0].w | Should -Be 'All Devices'; $data.as[0].st | Should -Be 'ch'; @($data.as[1].w).Count | Should -Be 0; $data.score | Should -Be 50
        (Invoke-Cr $old $new @{ IncludingAssignments = $true }).Products.Intune.Categories['Windows / Settings Catalog'].ComparisonRows[0].SourceAssignment | Should -Be 'Pilot'
        $snapshot = New-CrDoc 'S' $T1 (New-CrCatalog 'P' @{ a = 1 } 'Windows' @{ assignments = @() }) @{ OldestSnapshot = [datetime]'2026-01-02'; NewestSnapshot = [datetime]'2026-01-03' }
        $data = Get-CrData (Invoke-Cr $snapshot $new (@{ IncludingAssignments = $true } + $script:page)); ($data.as | Where-Object n -EQ 'P').st | Should -Be 'c' -Because 'unknown is not the same as not assigned'
    }
    It 'does not say that a policy is assigned differently when only the ID of a group differs' {
        $to = { param($group) @{ assignments = @(@{ target = @{ '@odata.type' = '#microsoft.graph.groupAssignmentTarget'; groupId = $group } }) } }
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 (New-CrCatalog 'P' @{ a = 1 } 'Windows' (& $to '10000000-0000-0000-0000-0000000000a1'))) (New-CrDoc 'B' $T2 (New-CrCatalog 'P' @{ a = 1 } 'Windows' (& $to '10000000-0000-0000-0000-0000000000a2'))) (@{ IncludingAssignments = $true } + $script:page)); $data.as[0].st | Should -Be 'u'
    }
    It 'does not pair <Type> with another name because the other properties are equal' -ForEach @(@{ Type = 'Intune iOS Store Apps'; Key = 'bundleId' }, @{ Type = 'Intune Script (Windows)'; Key = 'scriptContent' }) {
        $new = { param($n, $v) New-CrPolicy $n $Type @{ p1 = 'x'; p2 = 'y'; p3 = 'z'; p4 = 'q'; $Key = $v } 'Intune' 'Windows' 'Things' }
        $m = Invoke-Cr (New-CrDoc 'A' $T1 (& $new 'Adobe' 'aaaa')) (New-CrDoc 'B' $T2 (& $new 'WhatsApp' 'bbbb')); $m.Counters.Matched | Should -Be 0; $m.Counters.SourceOnly | Should -Be 5
        (Invoke-Cr (New-CrDoc 'A' $T1 (& $new 'Adobe' 'aaaa')) (New-CrDoc 'B' $T2 (& $new 'WhatsApp' 'aaaa'))).AlignmentScore | Should -Be 100 -Because 'the same file under another name is the same thing'
    }
    It 'lists a setting that is set twice with other values, and which policy has which value' {
        $old = New-CrDoc 'A' $T1 @((New-CrCatalog 'One' @{ a = 1; b = 1 }), (New-CrCatalog 'Two' @{ a = 2; b = 1 })); $data = Get-CrData (Invoke-Cr $old (New-CrDoc 'B' $T2 (New-CrCatalog 'N' @{ a = 1 })) $script:page)
        @($data.twice).Count | Should -Be 1; $data.twice[0].o[0][1] | Should -Be 'One'; $data.twice[0].o[1][0] | Should -Be '2'
        ($data.t.g.rows | Where-Object { $_.q }).q[0] | Should -Be @('One', 'Two')
    }
    It 'lists deprecated settings, also when both sides have them' {
        & $script:M { $script:InforcerSettingsCatalog = @{ 'x_old' = @{ DisplayName = 'Old thing (deprecated)'; Description = ''; Options = @{}; CategoryName = 'Edge' } } }
        try { $p = New-CrCatalog 'P' @{ x_old = 1; y = 1 }; $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 $p) (New-CrDoc 'B' $T2 $p) $script:page) } finally { & $script:M { $script:InforcerSettingsCatalog = $null } }
        @($data.old).Count | Should -Be 1; $data.old[0].n | Should -Be 'Old thing (deprecated)'
    }
    It 'reads a setting the same way live and from a snapshot, and leaves out the ID of its entry' -Tag 'Readable' {
        $wrap = { param($d) @{ data = $d; policyGuid = 'Inforcer-12-1' } }; $sms = { param($id, $state) @{ SmsAuthConfig = @{ id = $id; state = $state } } }
        $make = { param($d) $p = New-CrPolicy 'SmsAuthConfig' 'Azure AD' $d 'Entra' 'Settings' 'All'; $p | Add-Member friendlyName 'SMS Authentication configuration'; $p }
        $m = Invoke-Cr (New-CrDoc 'A' $T1 (& $make (& $wrap (& $sms 'Sms' 'enabled')))) (New-CrDoc 'B' $T2 (& $make (& $sms 'Inforcer-12-1' 'enabled'))); $m.AlignmentScore | Should -Be 100; $m.TotalItems | Should -Be 1
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 (& $make (& $wrap (& $sms 'Sms' 'enabled')))) (New-CrDoc 'B' $T2 (& $make (& $sms 'Inforcer-12-1' 'disabled'))) $script:page)
        @($data.t[0].g.rows).Count | Should -Be 1; $data.t[0].g[0].rows[0].n | Should -BeExactly 'State'; $data.t[0].g[0].new | Should -BeExactly 'SMS Authentication configuration'; $data.t[0].one | Should -BeTrue
    }
    It 'knows the ID of the tenant a baseline comes from, and still sees another ID' -Tag 'Readable' {
        $side = { param($tenant, $value) $p = New-CrCatalog 'OneDrive' @{ allowtenant = $value }; $p | Add-Member msTenantId $tenant; New-CrDoc 'X' 'baseline-id' $p }; $t3 = '00000000-1111-0000-0000-000000000003'
        (Invoke-Cr (& $side $T1 $T1) (& $side $T2 $T2)).AlignmentScore | Should -Be 100
        (Invoke-Cr (& $side $T1 $T1) (& $side $T2 $t3)).Counters.Conflicting | Should -Be 1
    }
    It 'puts deprecated settings and settings that are set more than once under their own policy type' -Tag 'Readable' {
        & $script:M { $script:InforcerSettingsCatalog = @{ 'x_old' = @{ DisplayName = 'Old thing (deprecated)'; Description = ''; Options = @{}; CategoryName = 'Edge' } } }
        try { $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 @((New-CrCatalog 'P' @{ x_old = 1; y = 1 } 'macOS'), (New-CrCatalog 'Q' @{ y = 2 } 'macOS'))) (New-CrDoc 'B' $T2 (New-CrCatalog 'P' @{ x_old = 1; y = 1 } 'macOS')) $script:page) } finally { & $script:M { $script:InforcerSettingsCatalog = $null } }
        $crumbs = @($data.t.crumb) + @($data.rest.crumb); $data.old[0].at | Should -BeExactly 'Intune > macOS > Settings Catalog'; $crumbs | Should -Contain $data.old[0].at; $crumbs | Should -Contain $data.twice[0].at
    }
    It 'names the users of a Conditional Access policy in plain words' -Tag 'Readable' {
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 (New-CrAccess 'MFA' @{ includeUsers = @('All'); excludeGroups = @('10000000-0000-0000-0000-0000000000a1') })) (New-CrDoc 'B' $T2 (New-CrAccess 'MFA' @{ includeUsers = @('All') })) $script:page)
        @($data.t[0].g.rows.n) | Should -Contain 'Groups left out'; @($data.t[0].g.rows.n) | Should -Not -Match ': '
    }
    It 'shows a list of more than 2000 characters in full, not a hash' {
        $apps = @(1..200 | ForEach-Object { "com.example.application$_" }); $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 @()) (New-CrDoc 'B' $T2 (New-CrPolicy 'MAM' 'Managed App Policies' @{ apps = $apps })) $script:page)
        @($data.t.g.rows.w).Count | Should -Be 200; $data.t.g.rows.w | Should -Contain 'com.example.application200'
    }
    It 'compares protected apps by app, not by the version number of the entry' {
        $app = { param($v) @{ apps = @(@{ id = "a$v"; version = $v; mobileAppIdentifier = @{ '@odata.type' = '#microsoft.graph.iosMobileAppIdentifier'; bundleId = 'com.example.mail' } }) } }
        $m = Invoke-Cr (New-CrDoc 'A' $T1 (New-CrPolicy 'MAM' 'Managed App Policies' (& $app '1'))) (New-CrDoc 'B' $T2 (New-CrPolicy 'MAM' 'Managed App Policies' (& $app '2'))); $m.AlignmentScore | Should -Be 100
    }
    It 'compares a custom compliance policy rule by rule, also what the user reads' {
        $rules = { param($op, $text) New-CrPolicy 'Custom' 'Device Compliance Policy' @{ '@odata.type' = '#microsoft.graph.windows10CompliancePolicy'; rulesContent = (@{ Rules = @(@{ SettingName = 'Bios'; Operator = 'GreaterEquals'; DataType = 'Version'; Operand = $op; RemediationStrings = @(@{ Language = 'en_US'; Title = $text }) }, @{ SettingName = 'Tpm'; Operator = 'IsEquals'; DataType = 'Boolean'; Operand = $true }) } | ConvertTo-Json -Depth 9) } 'Intune' 'Windows' 'Compliance Policies' }
        $m = Invoke-Cr (New-CrDoc 'A' $T1 (& $rules '2.3' 'Old')) (New-CrDoc 'B' $T2 (& $rules '2.4' 'Old')); $m.Counters.Matched | Should -Be 2; $m.Counters.Conflicting | Should -Be 1
        $row = $m.Products.Intune.Categories.Values.ComparisonRows | Where-Object Status -EQ 'Conflicting'; $row.Name | Should -Be 'Custom rule: Bios'; $row.SourceValue | Should -Be 'GreaterEquals 2.3 (Version)'
        (Invoke-Cr (New-CrDoc 'A' $T1 (& $rules '2.3' 'Old')) (New-CrDoc 'B' $T2 (& $rules '2.3' 'New'))).Counters.Conflicting | Should -Be 1
    }
    It 'keeps policies with the same name apart' {
        $p = { param($id, $v) New-CrPolicy 'Language Pack' 'Detection and Remediation Script' @{ detectionScriptContent = $v } 'Intune' 'All' 'Scripts' $id }
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 @((& $p 'aaaaaaaa-0000-0000-0000-000000000001' 'one'), (& $p 'bbbbbbbb-0000-0000-0000-000000000002' 'two'))) (New-CrDoc 'B' $T2 @()) $script:page)
        @($data.t[0].g).Count | Should -Be 2; $data.t[0].g.old | Should -Be @('Language Pack (aaaaaaaa)', 'Language Pack (bbbbbbbb)')
    }
    It 'pairs a policy with itself by its ID, also after a new name and other content' {
        $id = 'cccccccc-0000-0000-0000-000000000003'; $m = Invoke-Cr (New-CrDoc 'A' $T1 (New-CrPolicy 'Alpha' 'Mail Flow Rules' @{ a = 1; b = 1; c = 1 } 'Exchange' 'Mail Flow' 'Rules' $id)) (New-CrDoc 'A' $T1 (New-CrPolicy 'Omega' 'Mail Flow Rules' @{ a = 2; b = 2; c = 2 } 'Exchange' 'Mail Flow' 'Rules' $id)); $m.Counters.Conflicting | Should -Be 3
    }
    It 'holds what is the same for every product, and says how much is left out' {
        $p = New-CrPolicy 'Rule' 'Mail Flow Rules' @{ a = 1; comment = 'x' } 'Exchange' 'Mail Flow' 'Rules'; $q = New-CrPolicy 'Rule' 'Mail Flow Rules' @{ a = 1 } 'Exchange' 'Mail Flow' 'Rules'
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 $p) (New-CrDoc 'B' $T2 $q) $script:page); @($data.t).Count | Should -Be 0; $data.rest[0].g[0].rows[0].st | Should -Be 's'; $data.hidden | Should -Be 1
    }
    It '-Migration turns on what a change means and what to do' {
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 (New-CrAccess 'MFA' @{ includeUsers = @('All') })) (New-CrDoc 'B' $T2 @()) (@{ Migration = $true } + $script:page)); $data.move | Should -BeTrue
    }
    It 'writes no script text to the agent file, wherever it sits: <Case>' -Tag 'Block2' -ForEach @(
        @{ Case = 'the rules of a Win32 app'; Type = 'Win32 App'; Data = @{ rules = @(@{ kind = 'script'; path = 'x'; scriptContent = 'Write-Host SECRETVALUE' }) } }
        @{ Case = 'a long OMA-URI value'; Type = 'Device Configuration Policy'; Data = @{ '@odata.type' = '#microsoft.graph.windows10CustomConfiguration'; omaSettings = @(@{ omaUri = './a'; value = 'SECRETVALUE' * 200 }) } }
    ) {
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 (New-CrPolicy 'P' $Type $Data)) (New-CrDoc 'B' $T2 @()) (@{ AgentFile = "$TestDrive/secret.json" } + $script:page))
        $file = Get-Content "$TestDrive/secret.json" -Raw; $file | Should -Not -Match 'SECRETVALUE'; $file | Should -Match 'sha256:'
        ($data.t | ConvertTo-Json -Depth 20) | Should -Match 'SECRETVALUE' -Because 'the page shows it in full'
    }
    It 'sees that only the script in the rules of an app differs' -Tag 'Block2' {
        $app = { param($text) New-CrPolicy 'P' 'Win32 App' @{ rules = @(@{ path = 'x'; scriptContent = $text }) } }
        (Invoke-Cr (New-CrDoc 'A' $T1 (& $app 'one')) (New-CrDoc 'B' $T2 (& $app 'two'))).Counters.Conflicting | Should -Be 1
    }
    It 'writes the report to a folder with brackets, also with very long names' -Tag 'Block2' {
        $file = Invoke-Cr (New-CrDoc ('A' * 200) $T1 (New-CrCatalog 'P' @{ a = 1 })) (New-CrDoc ('B' * 200) $T2 (New-CrCatalog 'P' @{ a = 1 })) @{ OutputPath = Join-Path $TestDrive 'reports [2026]'; Show = $false }
        Test-Path -LiteralPath $file.FullName | Should -BeTrue; $file.Name.Length | Should -BeLessThan 180
    }
    It 'the model says what was left out' -Tag 'Block3' {
        $p = New-CrCatalog 'Core' @{ a = 1 }
        $m = Invoke-Cr (New-CrDoc 'A' $T1 $p) (New-CrDoc 'B' $T2 $p); $m.Complete | Should -BeTrue; @($m.Notes).Count | Should -Be 0
        $m = Invoke-Cr (New-CrDoc 'A' $T1 $p) (New-CrDoc 'B' $T2 $p) @{ PolicyNameFilter = 'core' } @{ Source = @('Some type'); Destination = @() }
        $m.Complete | Should -BeFalse; "$($m.Notes)" | Should -Match "'core' in their name"; "$($m.Notes)" | Should -Match 'Some type'
    }
    It 'says that the comparison is incomplete, and what lies outside the baseline' -Tag 'Gaps' {
        $empty = New-CrPolicy 'Empty' 'SharePoint' @{} 'SharePoint'; $empty.policyData = $null; $in = New-CrCatalog 'P' @{ a = 1 }
        $new = New-CrDoc 'B' $T2 @($in, (New-CrCatalog 'Own' @{ z = 1 })) @{ ScopeIds = [System.Collections.Generic.HashSet[string]]::new([string[]]@($in.id)) }
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 @((New-CrCatalog 'P' @{ a = 1 }), $empty)) $new $script:page)
        $data.notes[0] | Should -Match '^This comparison is incomplete.*Empty'; "$($data.notes)" | Should -Match 'B has 1 more policies outside the baseline'
    }
    It 'the model holds what is not in the data and what is set twice, and counts a joined setting once' -Tag 'Gaps' {
        $m = Invoke-Cr (New-CrDoc 'A' $T1 @((New-CrAccess 'MFA' @()), (New-CrCatalog 'One' @{ a = 1 }), (New-CrCatalog 'Two' @{ a = 2 }), (New-CrCatalog 'Dev' @{ device_vendor_msft_x = 1 }))) (New-CrDoc 'B' $T2 @((New-CrAccess 'MFA' @()), (New-CrCatalog 'Usr' @{ user_vendor_msft_x = 1 })))
        @($m.ManualReview['Not in the data']).Count | Should -Be 1; @($m.ManualReview['Duplicate Settings (Different Values)']).Count | Should -Be 2
        @($m.Products.Intune.Categories.Values.ComparisonRows | Where-Object { $_.SettingPath -like '*msft_x' }).Count | Should -Be 1
    }
    It 'refuses to make a page that leaves out a difference' -Tag 'Gaps' {
        Mock -ModuleName InforcerCommunity ConvertTo-InforcerComparisonRow { }
        $null = Invoke-Cr (New-CrDoc 'A' $T1 (New-CrCatalog 'P' @{ a = 1 })) (New-CrDoc 'B' $T2 (New-CrCatalog 'P' @{ a = 2 }))   # fills $CrData
        $null = Compare-InforcerEnvironments -SourceTenantId 1 -DestinationTenantId 2 -ErrorVariable e -ErrorAction SilentlyContinue 3>$null 6>$null
        "$($e.Exception.Message)" | Should -Match 'would show 0 of 1 differences'
    }
    It 'raises no errors of its own while it reads values' {
        $old = New-CrDoc 'A' $T1 (New-CrPolicy 'S' 'SharePoint' @{ list = @('a', 'b'); text = 'Uses [a} loose] {brackets'; open = '[never closed' } 'SharePoint' 'All' 'Settings')
        $null = Invoke-Cr $old (New-CrDoc 'B' $T2 @())   # fills $CrData
        $null = Compare-InforcerEnvironments -SourceTenantId 1 -DestinationTenantId 2 -ErrorVariable found -ErrorAction SilentlyContinue 3>$null 6>$null; @($found).Count | Should -Be 0
    }
}

Describe 'Get-InforcerComparisonData' {
    BeforeEach { Mock -ModuleName InforcerCommunity Write-Host { } }
    It 'adds the rules and the script of a custom compliance policy from Graph' {
        $r = & $script:M {
            Mock Get-InforcerDocData -ModuleName InforcerCommunity {
                @{ TenantId = "$TenantId"; Tenant = [pscustomobject]@{ tenantFriendlyName = "T$TenantId" }; Policies = @(
                        [pscustomobject]@{ id = 'c'; displayName = 'Custom'; policyTypeId = 3; inforcerPolicyTypeName = 'Device Compliance Policy'; product = 'Intune'; primaryGroup = 'Windows'; secondaryGroup = 'Compliance Policies'; policyData = [pscustomobject]@{ id = 'c'; '@odata.type' = '#microsoft.graph.windows10CompliancePolicy' } }
                        [pscustomobject]@{ id = 's'; displayName = 'Check BIOS'; policyTypeId = 104; inforcerPolicyTypeName = 'Device Compliance Script'; product = 'Intune'; primaryGroup = 'Windows'; secondaryGroup = 'Scripts'; policyData = [pscustomobject]@{ id = 's'; detectionScriptContent = 'Write-Output 1' } }) }
            }
            Mock Resolve-InforcerGraphEnrichment -ModuleName InforcerCommunity { @{ ComplianceRulesMap = @{ c = '{ "Rules": [] }' }; ComplianceScriptLinkMap = @{ c = 's' } } }
            $d = Get-InforcerComparisonData -SourceTenantId 1 -DestinationTenantId 2 -FetchGraphData
            @{ Data = $d; Facts = @(Get-InforcerPolicyFact $d.SourceDocData.Policies) }
        }
        ($r.Facts | Where-Object Path -EQ 'rulesContent').Content | Should -Be '{ "Rules": [] }'
        ($r.Facts | Where-Object Path -EQ 'linkedComplianceScript').Value | Should -Be 'Check BIOS'
        Should -Invoke -ModuleName InforcerCommunity Resolve-InforcerGraphEnrichment -Times 2 -ParameterFilter { $ConditionalAccess -and $ComplianceRules }
    }
    It 'takes the policy types that could not be read from the data, whatever their name' -Tag 'Block2' {
        $r = & $script:M {
            Mock Get-InforcerDocData -ModuleName InforcerCommunity { @{ TenantId = $TenantId; Policies = @([pscustomobject]@{ id = 'p' }); FailedPolicyTypes = @(if ("$TenantId" -eq '1') { 'Cloud PC (User); Settings', 'Other type' }) } }
            Get-InforcerComparisonData -SourceTenantId 1 -DestinationTenantId 2 3>$null
        }
        $r.NotRead.Source | Should -Be @('Cloud PC (User); Settings', 'Other type'); @($r.NotRead.Destination).Count | Should -Be 0; $r.SourceName | Should -Be 'Tenant 1'
    }
    It 'stops when the baseline asked for cannot be used on the destination' -Tag 'Gaps' {
        $r = & $script:M {
            Mock Get-InforcerDocData -ModuleName InforcerCommunity { @{ TenantId = $TenantId; Policies = @([pscustomobject]@{ id = 'p' }) } }
            Mock Select-InforcerBaselinePolicies -ModuleName InforcerCommunity { }
            Get-InforcerComparisonData -SourceTenantId 1 -DestinationTenantId 2 -DestinationBaselineId 'Nope' -ErrorAction SilentlyContinue -ErrorVariable e; $script:TestError = $e
        }
        $r | Should -BeNullOrEmpty; & $script:M { "$($script:TestError[0].FullyQualifiedErrorId)" } | Should -Match 'DestBaselineFilterFailed'
    }
    It 'an inherited baseline keeps every policy of the destination and marks the ones in it' {
        $r = & $script:M {
            Mock Get-InforcerDocData -ModuleName InforcerCommunity { @{ TenantId = $TenantId; Policies = @([pscustomobject]@{ id = 'in' }, [pscustomobject]@{ id = 'out' }) } }
            Mock Select-InforcerBaselinePolicies -ModuleName InforcerCommunity { $DocData.Policies = @($DocData.Policies | Where-Object id -EQ 'in'); 'Base' }
            Get-InforcerComparisonData -SourceTenantId 1 -DestinationTenantId 2 -SourceBaselineId 'Base'
        }
        @($r.SourceDocData.Policies).Count | Should -Be 1; @($r.DestinationDocData.Policies).Count | Should -Be 2; @($r.DestinationDocData.ScopeIds) | Should -Be 'in'
    }
}

Describe 'A baseline against a tenant with more policies' {
    It 'finds a setting in any policy of the tenant, and leaves out what the other policies set besides' {
        $r = & $script:M {
            param($old, $new, $scope)
            $c = Compare-InforcerPolicySettings -Source @{ Policies = @($old) } -Destination @{ Policies = @($new); ScopeIds = [System.Collections.Generic.HashSet[string]]::new([string[]]@($scope)) } -IncludeDetail
            @{ Page = ConvertTo-InforcerComparisonPage -Comparison $c; Out = $c.detail.outOfScope }
        } (New-CrCatalog 'B' ([ordered]@{ a = 1; b = 1 })) @(($in = New-CrCatalog 'B' @{ a = 1; extra = 1 }), (New-CrCatalog 'Own' @{ b = 1; private = 1 })) $in.id
        $r.Page.counts.s | Should -Be 2; $r.Page.counts.o | Should -Be 0; $r.Page.counts.n | Should -Be 1 -Because '"private" is not about the baseline'; $r.Out | Should -Be 1
    }
}

Describe 'Data that is unusual but valid' -Tag 'Review3' {
    BeforeEach {
        Mock -ModuleName InforcerCommunity Test-InforcerSession { $true }
        Mock -ModuleName InforcerCommunity Import-InforcerSettingsCatalog { }
        Mock -ModuleName InforcerCommunity Get-InforcerComparisonData { $global:CrData }
    }
    BeforeAll {
        function global:New-CrGrant($Grant, $Session) {
            New-CrPolicy 'MFA' 'Conditional Access Policy' (@{ state = 'enabled'; conditions = @{ users = @{ includeUsers = @('All') }; applications = @{ includeApplications = @('All') } }; grantControls = $Grant } + $(if ($Session) { @{ sessionControls = $Session } } else { @{} })) 'Entra' 'Conditional Access' 'Policies'
        }
        function global:Format-Cr($Id, $Value, $Type = 'X') { & (Get-Module InforcerCommunity) { param($i, $v, $t) @(Format-InforcerSettingValue -Record @{ Type = $t; Name = $i; Id = $i } -Values $v) } $Id $Value $Type }
    }
    AfterAll { foreach ($f in 'New-CrGrant', 'Format-Cr') { Remove-Item "function:global:$f" -ErrorAction SilentlyContinue } }

    It 'takes braces in a policy name' {
        $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 (New-CrPolicy 'Policy {Win} A' 'Script' @{ a = 1; b = 2 })) (New-CrDoc 'B' $T2 (New-CrPolicy 'New {Win} {0}' 'Script' @{ a = 1; b = 3 })) $script:page)
        $data | Should -Not -BeNullOrEmpty
    }
    It 'takes an authentication strength of which only one side limits the passkeys' {
        $grant = { param($More) @{ operator = 'OR'; authenticationStrength = @{ id = 's'; displayName = 'Strong'; allowedCombinations = @('fido2') } + $More } }
        $limited = New-CrDoc 'A' $T1 (New-CrGrant (& $grant @{ combinationConfigurations = @(@{ allowedAAGUIDs = @('x') }) })); $plain = New-CrDoc 'B' $T2 (New-CrGrant (& $grant @{}))
        (Get-CrData (Invoke-Cr $limited $plain $script:page)).t[0].c[1] | Should -Be 1
        (Get-CrData (Invoke-Cr $plain $limited $script:page)).t[0].c[2] | Should -Be 1
    }
    It 'counts a list item that only has a name' {
        $p = { param($Names) New-CrPolicy 'P' 'SharePoint' @{ same = 1; list = @($Names | ForEach-Object { @{ name = $_ } }) } 'SharePoint' 'All' 'Settings' }
        $m = Invoke-Cr (New-CrDoc 'A' $T1 (& $p @('One', 'Two'))) (New-CrDoc 'B' $T2 (& $p @('One')))
        $m.Counters.SourceOnly | Should -Be 1; $m.Counters.Matched | Should -Be 2
        $empty = New-CrPolicy 'P' 'SharePoint' @{ same = 1; list = @(@{ name = 'One'; value = $null }, @{ name = 'Two'; value = '' }) } 'SharePoint' 'All' 'Settings'
        (Invoke-Cr (New-CrDoc 'A' $T1 $empty) (New-CrDoc 'B' $T2 $empty)).TotalItems | Should -Be 1 -Because 'a name with an empty value is not a setting'
    }
    It 'says that a secret cannot be compared, whichever side has it' {
        $secret = { param($P) $P.policyData.settings += [pscustomobject]@{ settingInstance = [pscustomobject]@{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationSimpleSettingInstance'; settingDefinitionId = 'wifi'; simpleSettingValue = [pscustomobject]@{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationSecretSettingValue' } } }; $P }
        $with = New-CrDoc 'A' $T1 (& $secret (New-CrCatalog 'P' @{ a = 1 })); $without = New-CrDoc 'B' $T2 (New-CrCatalog 'P' @{ a = 1 })
        foreach ($sides in @($with, $without), @($without, $with)) {
            $data = Get-CrData (Invoke-Cr $sides[0] $sides[1] (@{ AgentFile = "$TestDrive/secret.json" } + $script:page))
            @($data.t.g.rows | Where-Object st -EQ 'c').Count | Should -Be 1
            $data.t[0].unknown | Should -BeFalse -Because 'the note about users is for Conditional Access'
            $file = Get-Content "$TestDrive/secret.json" -Raw | ConvertFrom-Json -Depth 100; $file.complete | Should -BeTrue; $file.counts.notComparable | Should -Be 1
        }
    }
    It 'sees "and" that becomes "or" between a control and an authentication strength' {
        $doc = { param($Name, $Id, $Operator) New-CrDoc $Name $Id (New-CrGrant @{ operator = $Operator; builtInControls = @('compliantDevice'); authenticationStrength = @{ id = 's'; displayName = 'Strong'; allowedCombinations = @('fido2') } }) }
        (Get-CrData (Invoke-Cr (& $doc 'A' $T1 'AND') (& $doc 'B' $T2 'OR') $script:page)).t[0].topics[0].st | Should -Be 'ch'
    }
    It 'shows a session rule that is switched off as off' {
        $doc = { param($Name, $Id, $On) New-CrDoc $Name $Id (New-CrGrant @{ operator = 'OR'; builtInControls = @('mfa') } @{ persistentBrowser = @{ isEnabled = $On; mode = 'never' }; signInFrequency = @{ isEnabled = $true; value = 4; type = 'hours' } }) }
        (Get-CrData (Invoke-Cr (& $doc 'A' $T1 $true) (& $doc 'B' $T2 $false) $script:page)).t[0].topics.st | Should -Contain 'ch'
        $off = New-CrDoc 'A' $T1 (New-CrGrant @{ operator = 'OR'; builtInControls = @('mfa') } @{ signInFrequency = @{ isEnabled = $false; value = 4; type = 'hours' } }); $none = New-CrDoc 'B' $T2 (New-CrGrant @{ operator = 'OR'; builtInControls = @('mfa') })
        ((Get-CrData (Invoke-Cr $off $none $script:page)).t[0].g.rows | Where-Object n -EQ 'Sign in again').o | Should -Be 'Off'
    }
    It 'shows the difference between <A> and <B>' -ForEach @(
        @{ Id = 'scheduledActionsForRule'; A = '[{scheduledActionConfigurations=[{actionType=block; gracePeriodHours=0}]}]'; B = '[{scheduledActionConfigurations=[{actionType=block; gracePeriodHours=0}, {actionType=retire; gracePeriodHours=72}]}]' }
        @{ Id = 'lockInSeconds'; A = '3600'; B = '3630' }
        @{ Id = 'lockInSeconds'; A = '30'; B = '45' }
    ) {
        (Format-Cr $Id $A) -join '|' | Should -Not -Be ((Format-Cr $Id $B) -join '|')
    }
    It 'keeps <Value> as it is when it is too large to read' -ForEach @(
        @{ Id = 'lockInSeconds'; Value = '99999999999999999999999' }, @{ Id = 'x'; Value = 'PT99999999999H' }, @{ Id = 'x'; Value = '99999999999.01:00:00' }, @{ Id = 'defender_schedulescantime'; Value = '99999999999' }
        @{ Id = 'x'; Value = 'S-1-12-1-9999999999-1-1-1' }, @{ Id = 'x'; Value = 'sha256:abc (99999999999 characters)' }
    ) { Format-Cr $Id $Value | Should -Be $Value }
    It 'takes text with thousands of brackets' { @(Format-Cr 'x' (('[' * 3000) + (']' * 3000))).Count | Should -Be 1 }
    It 'lists a deprecated setting under the platform of its own policy' {
        $doc = { param($Name, $Id) New-CrDoc $Name $Id @(foreach ($os in 'macOS', 'iOS') { New-CrCatalog $os @{ 'apple_deprecated' = 1 } $os }) }
        @((Get-CrData (Invoke-Cr (& $doc 'A' $T1) (& $doc 'B' $T2) $script:page)).old.at | Sort-Object) | Should -Be @('Intune > iOS > Settings Catalog', 'Intune > macOS > Settings Catalog')
    }
    It 'keeps a script in the Settings Catalog out of the agent file and shows it on the page' {
        $script = { param($Text) [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Text)) }
        $long = "#!/bin/sh`nPASSWORD=NotReal`n" + ("echo hello world`n" * 300)
        foreach ($pair in @($long, "$($long)exit 1`n"), @("echo NotReal and more text`n", "echo Other`n")) {
            $data = Get-CrData (Invoke-Cr (New-CrDoc 'A' $T1 (New-CrCatalog 'P' @{ linux_customconfig_script = & $script $pair[0] })) (New-CrDoc 'B' $T2 (New-CrCatalog 'P' @{ linux_customconfig_script = & $script $pair[1] })) (@{ AgentFile = "$TestDrive/linux.json" } + $script:page))
            Get-Content "$TestDrive/linux.json" -Raw | Should -Not -Match ([regex]::Escape((& $script $pair[0]).Substring(0, 12)))
            "$($data.text.PSObject.Properties.Value)" | Should -Match 'NotReal'
        }
    }
    It 'matches the one unnamed item of a group with the same item in a longer list' {
        $simple = { param($Value) @{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationSimpleSettingInstance'; settingDefinitionId = 'port'; simpleSettingValue = @{ value = $Value } } }
        $p = { param($Values) New-CrPolicy 'P' 'Intune Configuration Policies' @{ platforms = 'windows10'; settings = @(@{ settingInstance = @{ '@odata.type' = '#microsoft.graph.deviceManagementConfigurationGroupSettingCollectionInstance'; settingDefinitionId = 'rule'; groupSettingCollectionValue = @($Values | ForEach-Object { @{ children = @(& $simple $_) } }) } }) } }
        foreach ($sides in @(@(1), @(1, 2)), @(@(1, 2), @(1))) {
            $m = Invoke-Cr (New-CrDoc 'A' $T1 (& $p $sides[0])) (New-CrDoc 'B' $T2 (& $p $sides[1])); $m.Counters.Matched | Should -Be 1; $m.TotalItems | Should -Be 2
        }
        (Invoke-Cr (New-CrDoc 'A' $T1 (& $p @(1))) (New-CrDoc 'B' $T2 (& $p @(2)))).Counters.Conflicting | Should -Be 1 -Because 'one item against one item is a changed value'
    }
    It 'names a policy that is left out of an assignment, and the filter' {
        $target = { param($Kind, $Group) @{ target = @{ '@odata.type' = "#microsoft.graph.$Kind"; groupId = $Group; deviceAndAppManagementAssignmentFilterId = '10000000-0000-0000-0000-0000000000f1'; deviceAndAppManagementAssignmentFilterType = 'include' } } }
        $p = New-CrCatalog 'P' @{ a = 1 } 'Windows' @{ assignments = @((& $target 'allLicensedUsersAssignmentTarget'), (& $target 'exclusionGroupAssignmentTarget' '10000000-0000-0000-0000-0000000000a1')) }
        $maps = @{ GraphMaps = @{ GroupNameMap = @{ '10000000-0000-0000-0000-0000000000a1' = 'Pilot' }; FilterMap = @{ '10000000-0000-0000-0000-0000000000f1' = [pscustomobject]@{ displayName = 'Laptops'; rule = 'x' } } } }
        $old = New-CrDoc 'A' $T1 $p; $old.GraphMaps = $maps.GraphMaps; $new = New-CrDoc 'B' $T2 $p; $new.GraphMaps = $maps.GraphMaps
        $text = (Get-CrData (Invoke-Cr $old $new (@{ IncludingAssignments = $true } + $script:page))).as | ConvertTo-Json -Depth 10
        $text | Should -Match 'All Users \(include: Laptops\)'; $text | Should -Match 'Left out: Pilot \(include: Laptops\)'
    }
    It '-FetchGraphData asks Microsoft Graph for the users of Conditional Access' {
        $names = & $script:M {
            Mock Connect-InforcerGraph -ModuleName InforcerCommunity { $true }
            Mock Invoke-InforcerGraphRequest -ModuleName InforcerCommunity { if ($Body) { $script:CrBody = $Body; @{ value = @([pscustomobject]@{ id = '10000000-0000-0000-0000-0000000000b1'; displayName = 'Emergency account' }) } } }
            $users = [pscustomobject]@{ includeUsers = @('All'); excludeUsers = @('10000000-0000-0000-0000-0000000000b1') }
            (Resolve-InforcerGraphEnrichment -DocData @{ Policies = @([pscustomobject]@{ policyData = [pscustomobject]@{ conditions = [pscustomobject]@{ users = $users } } }) } -ConditionalAccess 6>$null 3>$null).GroupNameMap
        }
        $names['10000000-0000-0000-0000-0000000000b1'] | Should -Be 'Emergency account'
    }
}
