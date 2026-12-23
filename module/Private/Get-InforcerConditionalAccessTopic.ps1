# Conditional Access by topic: what each side does about MFA, devices, risk and so on, with the policies behind it.
# Only fixed rules. For a plain MFA policy its users decide whether it is for admins, guests or everyone. Baselines and
# backups do not have the users: then its name decides, and a name no rule knows goes to 'Other MFA policies'.

$script:InforcerCaTopics = 'MFA for admins', 'MFA for all users', 'MFA for guests', 'Other MFA policies', 'Admin portals and Azure', 'Registering MFA methods and devices', 'Which devices and apps get in', 'Where people sign in from', 'How long people stay signed in', 'Sign-in tied to the device', 'Risky users and sign-ins', 'Old and unsafe ways to sign in', 'Other policies'
$script:InforcerCaHidden = 'conditions.users', 'grantControls.authenticationStrength.description', 'grantControls.authenticationStrength.displayName', 'grantControls.authenticationStrength.id', 'grantControls.authenticationStrength.policyType', 'grantControls.authenticationStrength.requirementsSatisfied', 'grantControls.operator', 'sessionControls.persistentBrowser.isEnabled', 'sessionControls.signInFrequency.isEnabled', 'templateId'
$script:InforcerCaWords = ConvertTo-InforcerOrdinalMap @'
All => All apps
all => All
other => Other old clients
browser => Browser
never => Never
always => Always
enabled => On
disabled => Off
enabledForReportingButNotEnforced => Report-only
true => Yes
AllTrusted => All trusted locations
block => Block access
compliantApplication => App protection policy
approvedApplication => Approved app
'@
# Property and its name on a policy card, in reading order.
$script:InforcerCaLines = @(
    , @('conditions.users.includeUsers', 'Users')
    , @('conditions.users.includeGroups', 'Groups')
    , @('conditions.users.includeRoles', 'Admin roles')
    , @('conditions.users.includeGuestsOrExternalUsers.guestOrExternalUserTypes', 'Guests')
    , @('conditions.users.excludeUsers', 'Users left out')
    , @('conditions.users.excludeGroups', 'Groups left out')
    , @('conditions.users.excludeRoles', 'Admin roles left out')
    , @('conditions.users.excludeGuestsOrExternalUsers.guestOrExternalUserTypes', 'Guests left out')
    , @('conditions.applications.includeApplications', 'Apps')
    , @('conditions.applications.excludeApplications', 'Apps left out')
    , @('conditions.applications.includeUserActions', 'When')
    , @('conditions.clientAppTypes', 'Used through')
    , @('conditions.platforms.includePlatforms', 'Platforms')
    , @('conditions.platforms.excludePlatforms', 'Platforms left out')
    , @('conditions.locations.includeLocations', 'Locations')
    , @('conditions.locations.excludeLocations', 'Locations left out')
    , @('conditions.authenticationFlows.transferMethods', 'Way of signing in')
    , @('conditions.signInRiskLevels', 'Sign-in risk')
    , @('conditions.userRiskLevels', 'User risk')
    , @('grantControls.builtInControls', 'Asks for')
    , @('grantControls.authenticationStrength.allowedCombinations', 'MFA methods')
    , @('sessionControls.persistentBrowser.mode', 'Browser remembers the sign-in')
    , @('sessionControls.applicationEnforcedRestrictions.isEnabled', 'Limits set in the app itself')
    , @('sessionControls.secureSignInSession.isEnabled', 'Sign-in tied to the device')
)
# Admin portals, Azure management, Azure DevOps; and Intune enrollment.
$script:InforcerCaPortals = 'MicrosoftAdminPortals', '797f4846-ba00-4fd7-ba43-dac1f8f63013', '499b84ac-1321-427f-aa17-267ca6975798'
$script:InforcerCaEnrollment = 'd4ebce55-015a-49b5-a083-c84d1797ae8c'

function Test-InforcerRuleAny { param($Policies, [scriptblock]$Rule) foreach ($p in $Policies) { if (& $Rule $p) { return $true } }; $false }
function Test-InforcerRuleGone { param($From, $To, [scriptblock]$Rule) (Test-InforcerRuleAny $From $Rule) -and -not (Test-InforcerRuleAny $To $Rule) }

$script:InforcerCaPhish = { $args[0].Methods.Count -and -not @($args[0].Methods | Where-Object { $_ -cnotin 'fido2', 'windowsHelloForBusiness', 'x509CertificateMultiFactor' }).Count }
$script:InforcerCaAnyForm = { $args[0].Controls -ccontains 'mfa' }
# Fixed texts: shown when the rule holds for the source ($o) and destination ($n) policies of the topic.
$script:InforcerCaTexts = @(
    @{ Topic = 'MFA'; Title = 'No longer phishing-resistant only'; Means = 'Methods that are easier to steal, such as a password with a push message, are accepted again.'; Do = 'Decide whether this is acceptable. If not, keep the current policy as an exception.'; Link = ''
        When = { param($o, $n) (Test-InforcerRuleGone $o $n $script:InforcerCaPhish) } }
    @{ Topic = 'MFA'; Title = 'Phishing-resistant MFA only'; Means = 'People without a passkey, Windows Hello or a certificate cannot sign in.'; Do = 'Give everyone in this policy such a method first, and start in report-only.'; Link = ''
        When = { param($o, $n) (Test-InforcerRuleGone $n $o $script:InforcerCaPhish) } }
    @{ Topic = 'MFA'; Title = 'A fixed list of MFA methods'; Means = 'People who only use a method that is not on the list cannot sign in until they add another one. Teams meeting rooms do not support such a list.'; Do = 'Look up who uses other methods, and let them add one from the list. Leave the accounts of Teams meeting rooms out of the policy.'; Link = 'https://learn.microsoft.com/troubleshoot/microsoftteams/teams-rooms-and-devices/check-conditional-access-policies-unsupported-settings'
        When = { param($o, $n) (Test-InforcerRuleAny $o $script:InforcerCaAnyForm) -and (Test-InforcerRuleAny $n { $args[0].Methods.Count }) -and -not (Test-InforcerRuleAny $n $script:InforcerCaAnyForm) -and -not (Test-InforcerRuleAny $o { $args[0].Methods.Count }) } }
    @{ Topic = 'MFA'; Title = 'New MFA policy'; Means = 'People who have not used MFA before must set it up.'; Do = 'Start in report-only and look in the sign-in logs who is affected.'; Link = ''
        When = { param($o, $n) (Test-InforcerRuleAny $n { $args[0].Mfa }) -and -not $o.Count } }
    @{ Topic = 'MFA'; Title = 'MFA policy goes away'; Means = 'No policy in this topic asks for MFA any more. Another policy may still do so.'; Do = 'Check whether another policy covers the same people before you remove this one.'; Link = ''
        When = { param($o, $n) (Test-InforcerRuleAny $o { $args[0].Mfa }) -and -not $n.Count } }
    @{ Topic = 'Admin portals and Azure'; Title = 'The block goes away'; Means = 'People without an admin role can open the portals. Their role still decides what they can change.'; Do = 'Decide whether this is acceptable. If not, keep the current policy as an exception.'; Link = ''
        When = { param($o, $n) (Test-InforcerRuleGone $o $n { $args[0].Block }) } }
    @{ Topic = 'Admin portals and Azure'; Title = 'The portals are blocked'; Means = 'People in this policy can no longer open the admin portals.'; Do = 'Check that every admin is left out of the policy.'; Link = ''
        When = { param($o, $n) (Test-InforcerRuleGone $n $o { $args[0].Block }) } }
    @{ Topic = 'Registering MFA methods and devices'; Title = 'No rule for registering MFA methods'; Means = 'For an account without MFA, someone with only the password can register their own method.'; Do = 'Make sure everyone has registered a method first. For new people, use a temporary code.'; Link = 'https://learn.microsoft.com/entra/identity/conditional-access/policy-all-users-security-info-registration'
        When = { param($o, $n) (Test-InforcerRuleGone $o $n { $args[0].Actions -match 'registersecurityinfo' }) } }
    @{ Topic = 'Registering MFA methods and devices'; Title = 'A rule for registering MFA methods'; Means = 'People who do not meet the demand cannot register a method. Since July 6, 2026 this also holds for setting up Windows Hello for Business and macOS Platform SSO.'; Do = 'Decide how new people register their first method, for example with a temporary code.'; Link = 'https://learn.microsoft.com/entra/identity/conditional-access/policy-all-users-security-info-registration'
        When = { param($o, $n) (Test-InforcerRuleGone $n $o { $args[0].Actions -match 'registersecurityinfo' }) } }
    @{ Topic = 'Registering MFA methods and devices'; Title = 'A rule for registering devices'; Means = 'People must meet this demand when they set up a new computer or phone.'; Do = 'Set "Require Multifactor Authentication to register or join devices" to No in the Entra device settings. Otherwise the policy does not work properly.'; Link = 'https://learn.microsoft.com/entra/identity/conditional-access/policy-all-users-device-registration'
        When = { param($o, $n) (Test-InforcerRuleGone $n $o { $args[0].Actions -match 'registerdevice' }) } }
    @{ Topic = 'Registering MFA methods and devices'; Title = 'No rule for Intune enrollment'; Means = 'People no longer get this extra question when they enroll a device.'; Do = ''; Link = ''
        When = { param($o, $n) (Test-InforcerRuleGone $o $n { $args[0].Enrollment }) } }
    @{ Topic = 'Which devices and apps get in'; Title = 'A managed device is no longer needed'; Means = 'Someone with a stolen password and an approved MFA request gets in from any computer.'; Do = 'Decide whether this is acceptable. If not, keep the current policy as an exception.'; Link = ''
        When = { param($o, $n) (Test-InforcerRuleGone $o $n { $args[0].Device }) } }
    @{ Topic = 'Which devices and apps get in'; Title = 'A managed device is needed'; Means = 'People on a device that is not managed lose access.'; Do = 'Check in the sign-in logs who uses such a device, and start in report-only.'; Link = ''
        When = { param($o, $n) (Test-InforcerRuleGone $n $o { $args[0].Device }) } }
    @{ Topic = 'Which devices and apps get in'; Title = 'Apps need app protection'; Means = 'An app that does not support app protection is blocked, such as the built-in mail app on a phone.'; Do = 'Deploy the app protection policies in Intune first, and start in report-only.'; Link = 'https://learn.microsoft.com/entra/identity/conditional-access/migrate-approved-client-app'
        When = { param($o, $n) (Test-InforcerRuleGone $n $o { $args[0].AppProtection }) } }
    @{ Topic = 'Which devices and apps get in'; Title = 'A policy asks for an approved client app'; Means = 'Such a policy is read-only since June 30, 2026. It keeps working, but it can only be turned off or deleted, and a new one cannot be made.'; Do = 'Ask for an app protection policy instead, in a new policy, and start in report-only.'; Link = 'https://learn.microsoft.com/entra/identity/conditional-access/migrate-approved-client-app'
        When = { param($o, $n) (Test-InforcerRuleAny (@($o) + @($n)) { $args[0].Controls -ccontains 'approvedApplication' }) } }
    @{ Topic = 'Which devices and apps get in'; Title = 'Other platforms are blocked'; Means = 'Devices on a platform that is not left out lose access, for example Linux or ChromeOS when they are not on the list.'; Do = 'Look in the sign-in logs for people on other platforms, and move them to another device.'; Link = 'https://learn.microsoft.com/entra/identity/conditional-access/policy-all-users-device-unknown-unsupported'
        When = { param($o, $n) (Test-InforcerRuleGone $n $o { $args[0].Block -and $args[0].PlatformsOut.Count }) } }
    @{ Topic = 'Which devices and apps get in'; Title = 'Other platforms are no longer blocked'; Means = 'Devices on any platform can sign in again if they meet the other policies.'; Do = ''; Link = ''
        When = { param($o, $n) (Test-InforcerRuleGone $o $n { $args[0].Block -and $args[0].PlatformsOut.Count }) } }
    @{ Topic = 'Where people sign in from'; Title = 'Named locations'; Means = 'A policy that uses a named location only works when that list is right.'; Do = 'Check the countries and IP addresses in the list, and leave out at least one emergency account.'; Link = ''
        When = { param($o, $n) [bool]$n.Count } }
    @{ Topic = 'Where people sign in from'; Title = 'The location no longer counts'; Means = 'Sign-ins from any country or address are treated the same.'; Do = 'Decide whether this is acceptable.'; Link = ''
        When = { param($o, $n) $o.Count -and -not $n.Count } }
    @{ Topic = 'How long people stay signed in'; Title = 'No more limits for unmanaged devices in the app'; Means = 'Limits in SharePoint and Exchange for unmanaged devices stop working.'; Do = 'If you limit downloads on unmanaged devices, keep the current policy as an exception.'; Link = ''
        When = { param($o, $n) (Test-InforcerRuleGone $o $n { $args[0].Limits }) } }
    @{ Topic = 'How long people stay signed in'; Title = 'More sign-ins in the browser'; Means = 'People sign in more often in the browser.'; Do = 'Tell people in advance.'; Link = 'https://learn.microsoft.com/entra/identity/conditional-access/concept-condition-filters-for-devices'
        When = { param($o, $n) (Test-InforcerRuleGone $n $o { $args[0].BrowserOnly -and $args[0].Frequency }) } }
    @{ Topic = 'How long people stay signed in'; Title = 'No fixed sign-in time outside the browser'; Means = 'A session stays open longer, so a stolen session is useful for longer.'; Do = 'Decide whether this is acceptable. If not, keep the current policy as an exception.'; Link = ''
        When = { param($o, $n) (Test-InforcerRuleGone $o $n { $args[0].Frequency -and -not $args[0].BrowserOnly }) } }
    @{ Topic = 'Sign-in tied to the device'; Title = 'Token protection for more apps'; Means = 'People who use one of these apps from an unregistered computer are asked to register it. Other clients can be blocked.'; Do = 'Start in report-only and look in the sign-in logs for blocked apps. Then add people step by step.'; Link = 'https://learn.microsoft.com/entra/identity/conditional-access/deployment-guide-token-protection-windows'
        When = { param($o, $n) (Test-InforcerRuleAny $n { $args[0].Token }) -and @($n.Apps | Where-Object { $_ -cnotin $o.Apps }).Count } }
    @{ Topic = 'Sign-in tied to the device'; Title = 'Token protection goes away'; Means = 'A stolen sign-in can be used on another computer again.'; Do = 'Decide whether this is acceptable.'; Link = 'https://learn.microsoft.com/entra/identity/conditional-access/deployment-guide-token-protection-windows'
        When = { param($o, $n) (Test-InforcerRuleGone $o $n { $args[0].Token }) } }
    @{ Topic = 'Risky users and sign-ins'; Title = 'No policy looks at risk'; Means = 'A sign-in that Microsoft marks as risky is no longer stopped.'; Do = 'These policies need Entra ID P2. If you have it, keep them as an exception.'; Link = 'https://learn.microsoft.com/entra/identity/conditional-access/concept-conditional-access-policy-common'
        When = { param($o, $n) (Test-InforcerRuleGone $o $n { $args[0].Risk }) } }
    @{ Topic = 'Risky users and sign-ins'; Title = 'Policies that look at risk'; Means = 'People with a risky sign-in or account are blocked or must prove who they are.'; Do = 'These policies need Entra ID P2. Check your licenses and start in report-only.'; Link = 'https://learn.microsoft.com/entra/identity/conditional-access/concept-conditional-access-policy-common'
        When = { param($o, $n) (Test-InforcerRuleGone $n $o { $args[0].Risk }) } }
    @{ Topic = 'Old and unsafe ways to sign in'; Title = 'A block goes away'; Means = 'A way of signing in that is blocked now, is allowed again.'; Do = 'Decide whether this is acceptable. If not, keep the current policy as an exception.'; Link = ''
        When = { param($o, $n) [bool]@($o.OldWays | Where-Object { $_ -and $_ -cnotin $n.OldWays }).Count } }
    @{ Topic = 'Old and unsafe ways to sign in'; Title = 'A new block'; Means = 'People, devices or scripts that sign in this way lose access.'; Do = 'Look in the sign-in logs who still uses it, and start in report-only.'; Link = ''
        When = { param($o, $n) [bool]@($n.OldWays | Where-Object { $_ -and $_ -cnotin $o.OldWays }).Count } }
)

function ConvertTo-InforcerCaText { param([string]$Value) if ($script:InforcerCaWords.ContainsKey($Value)) { return $script:InforcerCaWords[$Value] }; $text = ConvertTo-InforcerValueText $Value; if ($text.StartsWith('ID ')) { "To be checked: $text" } else { $text } }
function Join-InforcerCaText { param([string[]]$Items, [string]$Word = 'and') if ($Items.Count -lt 2) { return "$Items" }; "$($Items[0..($Items.Count - 2)] -join ', ') $Word $($Items[-1])" }

function Get-InforcerCaPolicy {
    # What the rules need to know about one policy. $Setting: path to value.
    param([string]$Name, $Setting)
    $list = { param($Path) , [string[]]@("$($Setting[$Path])".Trim('[', ']') -split ', ' | Where-Object { $_ }) }
    $on = { param($Path) $Setting["sessionControls.$Path.isEnabled"] -ceq 'true' }
    $controls = & $list 'grantControls.builtInControls'; $methods = & $list 'grantControls.authenticationStrength.allowedCombinations'; $clients = & $list 'conditions.clientAppTypes'; $apps = & $list 'conditions.applications.includeApplications'
    $flows = [string[]]@("$($Setting['conditions.authenticationFlows.transferMethods'])".Trim('[', ']') -split ',\s*' | Where-Object { $_ })
    $legacy = $clients.Count -and -not @($clients | Where-Object { $_ -cnotin 'exchangeActiveSync', 'other' }).Count
    [pscustomobject]@{
        Name = $Name; Setting = $Setting; Controls = $controls; Methods = $methods; Clients = $clients; Apps = $apps; Flows = $flows; Legacy = $legacy; OldWays = [string[]]@($flows; if ($legacy) { 'legacy' })
        Actions = & $list 'conditions.applications.includeUserActions'; SignInRisk = & $list 'conditions.signInRiskLevels'; UserRisk = & $list 'conditions.userRiskLevels'
        PlatformsIn = & $list 'conditions.platforms.includePlatforms'; PlatformsOut = & $list 'conditions.platforms.excludePlatforms'
        Risk = [bool]@($Setting.Keys | Where-Object { $_ -match 'riskLevels' -and "$($Setting[$_])".Trim('[', ']') }).Count
        Location = [bool]@($Setting.Keys | Where-Object { $_ -match '\.locations\.' -and "$($Setting[$_])".Trim('[', ']') }).Count
        Block = $controls -ccontains 'block'; Mfa = $controls -ccontains 'mfa' -or $methods.Count -gt 0; Device = [bool]@($controls | Where-Object { $_ -cin 'compliantDevice', 'domainJoinedDevice' }).Count
        AppProtection = [bool]@($controls | Where-Object { $_ -cin 'compliantApplication', 'approvedApplication' }).Count; Enrollment = $apps.Count -eq 1 -and $apps[0] -eq $script:InforcerCaEnrollment
        Frequency = & $on 'signInFrequency'; Browser = & $on 'persistentBrowser'; Limits = & $on 'applicationEnforcedRestrictions'; Token = & $on 'secureSignInSession'
        BrowserOnly = $clients.Count -eq 1 -and $clients[0] -ceq 'browser'; State = $(if ($Setting.Contains('state')) { "$($Setting['state'])" } else { 'enabled' })
    }
}

function Get-InforcerCaPolicyTopic {
    # The first rule that fits.
    param($Policy)
    if ($Policy.Risk) { return 'Risky users and sign-ins' }
    if ($Policy.Flows.Count -or $Policy.Legacy) { return 'Old and unsafe ways to sign in' }
    if ($Policy.Actions.Count -or $Policy.Enrollment) { return 'Registering MFA methods and devices' }
    if ($Policy.Token) { return 'Sign-in tied to the device' }
    if ($Policy.Location) { return 'Where people sign in from' }
    if (@($Policy.Apps | Where-Object { $_ -in $script:InforcerCaPortals }).Count) { return 'Admin portals and Azure' }
    if ($Policy.Frequency -or $Policy.Browser -or @($Policy.Setting.Keys | Where-Object { $_ -clike 'sessionControls.*' -and $_ -cnotin $script:InforcerCaHidden }).Count) { return 'How long people stay signed in' }
    if ($Policy.Device -or $Policy.AppProtection -or $Policy.PlatformsIn.Count -or $Policy.PlatformsOut.Count) { return 'Which devices and apps get in' }
    if (-not $Policy.Mfa) { return 'Other policies' }
    $s = $Policy.Setting
    if ($s.Contains('conditions.users.includeRoles')) { return 'MFA for admins' }
    if ("$($s['conditions.users.includeUsers'])" -cmatch '\bGuestsOrExternalUsers\b' -or @($s.Keys | Where-Object { $_ -clike 'conditions.users.includeGuests*' }).Count) { return 'MFA for guests' }
    if ("$($s['conditions.users.includeUsers'])" -ceq '[All]') { return 'MFA for all users' }
    switch -Regex ($Policy.Name) { 'guest|b2b|external' { return 'MFA for guests' } '\badmin' { return 'MFA for admins' } 'all users|everyone' { return 'MFA for all users' } }
    'Other MFA policies'
}

function Get-InforcerCaSummary {
    # One sentence, built from the values.
    param($Policy)
    $s = $Policy.Setting; $end = [System.Collections.Generic.List[string]]::new()
    $apps = [string[]]@(if ($Policy.Apps.Count -and -not ($Policy.Apps.Count -eq 1 -and $Policy.Apps[0] -ceq 'All')) { $known = foreach ($a in $Policy.Apps) { $t = ConvertTo-InforcerCaText $a; if ($t.StartsWith('To be checked')) { 'an app to be checked' } else { $t } }; $known | Where-Object { $_ -cne 'an app to be checked' }; $known | Where-Object { $_ -ceq 'an app to be checked' } })
    $platforms = if ($Policy.PlatformsIn.Count -and -not ($Policy.PlatformsIn.Count -eq 1 -and $Policy.PlatformsIn[0] -ceq 'all')) { Join-InforcerCaText @($Policy.PlatformsIn | ForEach-Object { ConvertTo-InforcerCaText $_ }) }
    $head = if ($Policy.Actions.Count) { "When $(Join-InforcerCaText @($Policy.Actions | ForEach-Object { (ConvertTo-InforcerCaText $_).ToLowerInvariant() })): " } else { '' }
    $risks = @(foreach ($r in @{ L = $Policy.SignInRisk; N = 'sign-in risk' }, @{ L = $Policy.UserRisk; N = 'user risk' }) { if ($r.L.Count) { "$(Join-InforcerCaText @('low', 'medium', 'high' | Where-Object { $_ -in $r.L }) 'or') $($r.N)" } })
    if ($risks.Count) { $head = "$(if ($head) { $head.Substring(0, $head.Length - 2) + ', at ' } else { 'At ' })$(Join-InforcerCaText $risks): " }
    if ($Policy.Block) {
        $what = if ($Policy.Flows.Count) { Join-InforcerCaText @($Policy.Flows | ForEach-Object { switch -CaseSensitive ($_) { 'deviceCodeFlow' { 'device code sign-in' } 'authenticationTransfer' { 'passing a sign-in to another device' } default { $_ } } }) }
                elseif ($Policy.Legacy) { 'legacy authentication' }
                elseif ($Policy.PlatformsOut.Count) { "all platforms except $(Join-InforcerCaText @($Policy.PlatformsOut | ForEach-Object { ConvertTo-InforcerCaText $_ }))" }
                elseif ($platforms) { $platforms } elseif ($apps.Count) { if ($apps.Count -lt 4) { Join-InforcerCaText $apps } else { "$($apps.Count) apps" } } elseif ($Policy.Location) { 'sign-in from chosen locations' } else { 'access' }
        $text = "blocks $what"
    } else {
        $need = @(foreach ($c in $Policy.Controls) { switch -CaseSensitive ($c) { 'mfa' { 'MFA in any form' } 'compliantDevice' { 'a compliant device' } 'domainJoinedDevice' { 'a hybrid joined device' } 'compliantApplication' { 'an app protection policy' } 'approvedApplication' { 'an approved app' } 'passwordChange' { 'a password change' } default { ConvertTo-InforcerCaText $c } } }
            if ($Policy.Methods.Count) { if (@($Policy.Methods | Where-Object { $_ -cnotin 'fido2', 'windowsHelloForBusiness', 'x509CertificateMultiFactor' }).Count) { "MFA with a fixed list of $($Policy.Methods.Count) methods" } else { 'phishing-resistant MFA only' } })
        $session = @(
            if ($Policy.Frequency) { if ($s['sessionControls.signInFrequency.frequencyInterval'] -ceq 'everyTime') { 'a new sign-in every time' } else { "a new sign-in every $($s['sessionControls.signInFrequency.value']) $($s['sessionControls.signInFrequency.type'])" } }
            if ($Policy.Browser) { "the browser $(if ($s['sessionControls.persistentBrowser.mode'] -ceq 'never') { 'never' } else { 'always' }) remembers the sign-in" }
            if ($Policy.Limits) { 'limits set in the app itself' }
            if ($Policy.Token) { 'the sign-in is tied to the device' })
        $text = @(if ($need.Count) { "asks for $(Join-InforcerCaText $need $(if ($s['grantControls.operator'] -ceq 'AND') { 'and' } else { 'or' }))" }; if ($session.Count) { Join-InforcerCaText $session }) -join '; '
        if (-not $text) { $text = 'see the policy below' }
        if ($apps.Count) { $end.Add("for $(if ($apps.Count -lt 4) { Join-InforcerCaText $apps } else { "$($apps.Count) apps" })") }
        if ($platforms) { $end.Add("on $platforms") }
    }
    if ($Policy.BrowserOnly) { $end.Add('in the browser') } elseif ($Policy.Clients.Count -eq 1 -and $Policy.Clients[0] -ceq 'mobileAppsAndDesktopClients') { $end.Add('in mobile and desktop apps') }
    if ($s['conditions.devices.deviceFilter.rule']) { $end.Add($(if ($s['conditions.devices.deviceFilter.mode'] -ceq 'exclude') { 'except for some devices' } else { 'only for some devices' })) }
    $result = "$head$text$(if ($end.Count) { ", $($end -join ', ')" }).$(if ($Policy.State -cne 'enabled') { " ($(ConvertTo-InforcerCaText $Policy.State))" })"
    $result.Substring(0, 1).ToUpperInvariant() + $result.Substring(1)
}

function Get-InforcerCaCard {
    # The policy as name and value lines. A property no rule knows is shown as it is, never dropped.
    param($Policy)
    $s = $Policy.Setting; $seen = [System.Collections.Generic.HashSet[string]]::new([string[]]$script:InforcerCaHidden, [System.StringComparer]::Ordinal)
    $words = { param($Path) , [string[]]@("$($s[$Path])".Trim('[', ']') -split $(if ($Path -clike '*UserTypes') { ',\s*' } else { ', ' }) | Where-Object { $_ } | ForEach-Object {
                if ($Path -cnotlike 'conditions.users.*') { ConvertTo-InforcerCaText $_ } else { switch -CaseSensitive ($_) { 'All' { 'Everyone' } 'None' { 'Nobody' } 'GuestsOrExternalUsers' { 'All guests' } default { ConvertTo-InforcerValueText $_ } } } }) }
    foreach ($line in $script:InforcerCaLines) {
        $path, $name = $line; if (-not $s.Contains($path) -or -not $seen.Add($path)) { continue }
        if ($path -ceq 'sessionControls.persistentBrowser.mode' -and -not $Policy.Browser) { continue }   # switched off
        $values = & $words $path
        if ($path -ceq 'conditions.clientAppTypes' -and "$values" -ceq 'All') { continue }   # the default: every client
        if ($name -ceq 'Platforms' -and "$values" -ceq 'All') { $values = @('All platforms') }
        if ($name -ceq 'Asks for') {
            if ($Policy.Block -and $values.Count -eq 1) { $name = 'Result' }
            elseif ($values.Count -gt 1) { $values = @(Join-InforcerCaText $values $(if ($s['grantControls.operator'] -ceq 'AND') { 'and' } else { 'or' })) }
            if (-not $Policy.Block -and $Policy.Controls -ccontains 'mfa') { , @($name, $values); $name = 'MFA methods'; $values = @('Any form of MFA') }
        }
        if ($path -clike '*allowedCombinations') { , @('Asks for', @('MFA')) }
        , @($name, $values)
    }
    if ($Policy.Controls.Count -and $Policy.Methods.Count) { , @($script:InforcerConditionalAccessNames['grantControls.operator'], @(Format-InforcerSettingValue -Record @{ Type = ''; Name = ''; Id = 'grantControls.operator' } -Values $(if ($s['grantControls.operator']) { $s['grantControls.operator'] } else { 'OR' }))) }
    if ($Policy.Frequency) {
        foreach ($part in 'frequencyInterval', 'value', 'type', 'authenticationType') { [void]$seen.Add("sessionControls.signInFrequency.$part") }
        , @('Sign in again', @($(if ($s['sessionControls.signInFrequency.frequencyInterval'] -ceq 'everyTime') { 'Every time' } else { "Every $($s['sessionControls.signInFrequency.value']) $($s['sessionControls.signInFrequency.type'])" })))
        if ($s['sessionControls.signInFrequency.authenticationType'] -cnotin $null, 'primaryAndSecondaryAuthentication') { , @('Sign in again with', (& $words 'sessionControls.signInFrequency.authenticationType')) }
    }
    if ($s.Contains('conditions.devices.deviceFilter.rule')) {
        [void]$seen.Add('conditions.devices.deviceFilter.rule'); [void]$seen.Add('conditions.devices.deviceFilter.mode')
        , @($(if ($s['conditions.devices.deviceFilter.mode'] -ceq 'exclude') { 'Devices left out' } else { 'Only these devices' }), @(Format-InforcerSettingValue -Record @{ Type = ''; Name = ''; Id = 'conditions.devices.deviceFilter.rule' } -Values $s['conditions.devices.deviceFilter.rule']))
    }
    foreach ($path in $s.Keys) { if ($path -cne 'state' -and -not $seen.Contains($path)) { $values = & $words $path; , @((ConvertTo-InforcerWords (($path -split '\.', 2)[-1] -replace '\W', ' ')), $(if ($values.Count) { $values } else { @("$($s[$path])") })) } }
    , @('State', @(ConvertTo-InforcerCaText $Policy.State))
}

function Get-InforcerConditionalAccessTopic {
    <#
    .SYNOPSIS
        Groups the Conditional Access policies of both sides by what they do (Private helper).
    .PARAMETER OldFacts
        Facts of the source, from Compare-InforcerPolicySettings -IncludeDetail.
    .PARAMETER NewFacts
        Facts of the destination.
    .OUTPUTS
        Per topic: t title, a and b one sentence per policy, st state (ch, o, n, s), o and w policy cards, notes fixed texts.
        A value on a card is [text, 1 when it differs].
    #>
    [CmdletBinding()]
    param([AllowNull()][object[]]$OldFacts, [AllowNull()][object[]]$NewFacts)
    $sides = foreach ($facts in $OldFacts, $NewFacts) {
        $byPolicy = [ordered]@{}
        foreach ($f in $facts) {
            if (-not $f -or $f.Type -ne 'Conditional Access Policy') { continue }
            if (-not $byPolicy.Contains("$($f.PolicyIndex)")) { $byPolicy["$($f.PolicyIndex)"] = @{ Name = $f.Policy; Setting = [ordered]@{}; Users = $null; Mine = $false } }
            if ($f.Users) { $byPolicy["$($f.PolicyIndex)"].Users = $f.Users; $byPolicy["$($f.PolicyIndex)"].Mine = [bool]$f.HasUsers }   # only one side has the users: they decide the topic of both
            $byPolicy["$($f.PolicyIndex)"].Setting[$f.Path] = $(if ($f.Long) { $f.Long } else { $f.Value })
        }
        , @($byPolicy.Values | ForEach-Object { 
                $policy = Get-InforcerCaPolicy $_.Name $_.Setting; $full = $policy; $users = @()
                if ($_.Users) {
                    $all = [ordered]@{}; foreach ($k in $_.Users.Keys) { $all[$k] = $_.Users[$k] }
                    if ($_.Mine) { $users = @(Get-InforcerCaCard (Get-InforcerCaPolicy $_.Name $all) | Where-Object { $_[0] -cne 'State' }) }
                    foreach ($k in $_.Setting.Keys) { $all[$k] = $_.Setting[$k] }; $full = Get-InforcerCaPolicy $_.Name $all
                }
                $policy | Add-Member -NotePropertyMembers @{ Topic = Get-InforcerCaPolicyTopic $full; UserLines = $users }; $policy
            })
    }
    foreach ($topic in $script:InforcerCaTopics) {
        $o = @(Sort-InforcerByKey @($sides[0] | Where-Object { $_.Topic -ceq $topic }) { $_.Name }); $n = @(Sort-InforcerByKey @($sides[1] | Where-Object { $_.Topic -ceq $topic }) { $_.Name })
        if (-not $o.Count -and -not $n.Count) { continue }
        $cards = @{ o = @($o | ForEach-Object { @{ Name = $_.Name; Lines = @(Get-InforcerCaCard $_); Users = $_.UserLines } }); n = @($n | ForEach-Object { @{ Name = $_.Name; Lines = @(Get-InforcerCaCard $_); Users = $_.UserLines } }) }
        $content = { param($List) (@($List | ForEach-Object { (@($_.Lines | ForEach-Object { "$($_[0])=$(@($_[1]) -join '|')" }) | Sort-Object -CaseSensitive) -join "`n" }) | Sort-Object -CaseSensitive) -join "`0" }
        $state = if (-not $o.Count) { 'n' } elseif (-not $n.Count) { 'o' } elseif ((& $content $cards.o) -ceq (& $content $cards.n)) { 's' } else { 'ch' }
        $values = @{}; foreach ($side in 'o', 'n') { $values[$side] = [ordered]@{}; foreach ($card in $cards[$side]) { foreach ($line in $card.Lines) { if (-not $values[$side].Contains($line[0])) { $values[$side][$line[0]] = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal) }; foreach ($v in $line[1]) { [void]$values[$side][$line[0]].Add($v) } } } }
        $build = {
            param($Card, [bool]$IsNew)
            $lines = [System.Collections.Generic.List[object]]::new()
            foreach ($line in $Card.Lines) {
                $name = $line[0]; $items = @($line[1])
                # New: a value no source policy in this topic has. Old: an item that leaves a list the other side keeps.
                $marked = @(foreach ($v in $items) {
                    $red = if ($IsNew) { $state -cne 's' -and -not ($values.o.Contains($name) -and $values.o[$name].Contains($v)) }
                           else { $state -ceq 'ch' -and $items.Count -gt 1 -and $values.n.Contains($name) -and @($items | Where-Object { $values.n[$name].Contains($_) }).Count -and -not $values.n[$name].Contains($v) }
                    , @($v, [int][bool]$red)
                })
                $lines.Add(@($name, [object[]]$marked))
            }
            if ($IsNew -and $n.Count -eq 1 -and $o.Count) {
                foreach ($name in $values.o.Keys) { if (-not $values.n.Contains($name) -and -not ($name -ceq 'Apps' -and $values.n.Contains('When'))) { $lines.Insert($lines.Count - 1, @($name, [object[]]@(, @('Not set', 1)))) } }
            }
            $at = 0; foreach ($line in $Card.Users) { $lines.Insert($at, @($line[0], [object[]]@($line[1] | ForEach-Object { , @($_, 0) }))); $at++ }   # shown, not compared
            [ordered]@{ p = $Card.Name; l = $lines.ToArray() }
        }
        $notes = @(foreach ($text in $script:InforcerCaTexts) { if ($state -cne 's' -and ($text.Topic -ceq $topic -or ($text.Topic -ceq 'MFA' -and $topic -clike '*MFA*' -and $topic -cnotlike 'Registering*')) -and (& $text.When $o $n)) { , @($text.Title, $text.Means, $text.Do, $text.Link) } })
        [ordered]@{ t = $topic; a = [object[]]@($o | ForEach-Object { Get-InforcerCaSummary $_ } | Select-Object -Unique); b = [object[]]@($n | ForEach-Object { Get-InforcerCaSummary $_ } | Select-Object -Unique); st = $state
            o = [object[]]@($cards.o | ForEach-Object { & $build $_ $false }); w = [object[]]@($cards.n | ForEach-Object { & $build $_ $true }); notes = [object[]]$notes }
    }
}
