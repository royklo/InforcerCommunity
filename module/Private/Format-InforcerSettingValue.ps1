# Readable names and values for the setting-by-setting report. Everything here is a fixed rule or a fixed word list:
# the same policy always reads the same, whichever baselines or tenants are compared.

function ConvertTo-InforcerOrdinalMap {
    # 'key => value' lines to a case-sensitive map ('All' and 'all' are different values in Graph).
    param([string]$Text)
    $map = [System.Collections.Generic.Dictionary[string, string]]::new([System.StringComparer]::Ordinal)
    foreach ($line in $Text -split '\r?\n') { $at = $line.IndexOf(' => '); if ($at -gt 0) { $map[$line.Substring(0, $at)] = $line.Substring($at + 4) } }
    $map
}

# Well-known IDs: Microsoft apps, Entra roles, passkey models, device classes.
$script:InforcerKnownIds = ConvertTo-InforcerOrdinalMap @'
00000002-0000-0ff1-ce00-000000000000 => Exchange Online
00000003-0000-0ff1-ce00-000000000000 => SharePoint Online
cc15fd57-2c6c-4117-a88c-83b1d56b4bbe => Microsoft Teams
0af06dc6-e4b5-4f28-818e-e78e62d137a5 => Windows 365
270efc09-cd0d-444b-a71f-39af4910ec45 => Windows Cloud Login
9cdead84-a844-4324-93f2-b2e6bb768d07 => Azure Virtual Desktop
797f4846-ba00-4fd7-ba43-dac1f8f63013 => Azure management
499b84ac-1321-427f-aa17-267ca6975798 => Azure DevOps
de8bc8b5-d9f9-48b1-a8ad-b748da725064 => Graph Explorer
fc780465-2017-40d4-a0c5-307022471b92 => Microsoft Defender for Endpoint
d4ebce55-015a-49b5-a083-c84d1797ae8c => Microsoft Intune Enrollment
17315797-102d-40b4-93e0-432062caca18 => Compliance Administrator
194ae4cb-b126-40b2-bd5b-6091b380977d => Security Administrator
62e90394-69f5-4237-9190-012177145e10 => Global Administrator
9b895d92-2cd3-44c7-9d02-a6ac2d5ea5c3 => Application Administrator
d2562ede-74db-457e-a7b6-544e236ebb61 => AI Administrator
1fe13547-53f6-408d-ac04-7f8eed167b38 => AI Reader
db506228-d27e-4b7d-95e5-295956d6615f => Agent ID Administrator
adb2368d-a9be-41b5-8667-d96778e081b0 => Agent ID Developer
6b942400-691f-4bf0-9d12-d8a254a2baf5 => Agent Registry Administrator
cf1c38e5-3621-4004-a7cb-879624dced7c => Application Developer
9c6df0f2-1e7c-4dc3-b195-66dfbd24aa8f => Attack Payload Author
c430b396-e693-46cc-96f3-db01bf8bb62a => Attack Simulation Administrator
58a13ea3-c632-46ae-9ee0-9c0d43cd7f3d => Attribute Assignment Administrator
ffd52fa5-98dc-465c-991d-fc073eb59f8f => Attribute Assignment Reader
8424c6f0-a189-499e-bbd0-26c1753c96d4 => Attribute Definition Administrator
1d336d2c-4ae8-42ef-9711-b3604ce3fc2c => Attribute Definition Reader
5b784334-f94b-471a-a387-e7219fc49ca2 => Attribute Log Administrator
9c99539d-8186-4804-835f-fd51ef9e2dcd => Attribute Log Reader
ecb2c6bf-0ab6-418e-bd87-7986f8d63bbe => Attribute Provisioning Administrator
422218e4-db15-4ef9-bbe0-8afb41546d79 => Attribute Provisioning Reader
c4e39bd9-1100-46d3-8c65-fb160da0071f => Authentication Administrator
25a516ed-2fa0-40ea-a2d0-12923a21473a => Authentication Extensibility Administrator
0b00bede-4072-4d22-b441-e7df02a1ef63 => Authentication Extensibility Password Administrator
0526716b-113d-4c15-b2c8-68e3c22b9f80 => Authentication Policy Administrator
e3973bdf-4987-49ae-837a-ba8e231c7286 => Azure DevOps Administrator
7495fdc4-34c4-4d15-a289-98788ce399fd => Azure Information Protection Administrator
ddc7372f-4ece-4e8d-8010-1b36d9992d23 => B2B Policy Administrator
aaf43236-0c0d-4d5f-883a-6955382ac081 => B2C IEF Keyset Administrator
3edaf663-341e-4475-9f94-5c398ef6c070 => B2C IEF Policy Administrator
b0f54661-2d74-4c50-afa3-1ec803f12efe => Billing Administrator
892c5842-a9a6-463a-8041-72aa08ca3cf6 => Cloud App Security Administrator
158c047a-c907-4556-b7ef-446551a6b5f7 => Cloud Application Administrator
7698a772-787b-4ac8-901f-60d6b08affd2 => Cloud Device Administrator
e6d1a23a-da11-4be4-9570-befc86d067a7 => Compliance Data Administrator
b1be1c3e-b65d-4f19-8427-f6fa0d97feb9 => Conditional Access Administrator
fc8ad4e2-40e4-4724-8317-bcda7503ecbf => Customer Delegated Admin Relationship Administrator
5c4f9dcd-47dc-4cf7-8c9a-9e4207cbfc91 => Customer LockBox Access Approver
38a96431-2bdf-4b4c-8b6e-5d3d8abac1a4 => Desktop Analytics Administrator
88d8e3e3-8f55-4a1e-953a-9b9898b8876b => Directory Readers
9360feb5-f418-4baa-8175-e2a00bac4301 => Directory Writers
8329153b-31d0-4727-b945-745eb3bc5f31 => Domain Name Administrator
e93e3737-fa85-474a-aee4-7d3fb86510f3 => Dragon Administrator
44367163-eba1-44c3-98af-f5787879f96a => Dynamics 365 Administrator
963797fb-eb3b-4cde-8ce3-5878b3f32a3f => Dynamics 365 Business Central Administrator
3f1acade-1e04-4fbc-9b69-f0302cd84aef => Edge Administrator
b6a27b2b-f905-4b2e-81b5-0d90e0ef1fdb => Entra Backup Administrator
f42252d9-5400-4d7b-b9ef-cc582dbb8577 => Entra Backup Reader
d35481f7-cda1-4fa2-8344-5a21f7f3724d => Entra Customer Lockbox Approver
58f930cc-fcf4-4152-852c-1d7dbf502139 => Entra SOC Identity Responder
29232cdf-9323-42fd-ade2-1d097af3e4de => Exchange Administrator
49eb8f75-97e9-4e37-9b2b-6c3ebfcffa31 => Exchange Backup Administrator
31392ffb-586c-42d1-9346-e59415a2cc4e => Exchange Recipient Administrator
dd13091a-6207-4fc0-82ba-3641e056ab95 => Extended Directory User Administrator
6e591065-9bad-43ed-90f3-e9424366d2f0 => External ID User Flow Administrator
0f971eea-41eb-4569-a71e-57bb8a3eff1e => External ID User Flow Attribute Administrator
be2f45a1-457d-42af-a067-6ec1fa63bc45 => External Identity Provider Administrator
a9ea8996-122f-4c74-9520-8edcd192826c => Fabric Administrator
f2ef992c-3afb-46b9-b7cf-a126ee74c451 => Global Reader
ac434307-12b9-4fa1-a708-88bf58caabc1 => Global Secure Access Administrator
843318fb-79a6-4168-9e6f-aa9a07481cc4 => Global Secure Access Log Reader
fdd7a751-b60b-444a-984c-02652fe8fa1c => Groups Administrator
95e79109-95c0-4d8e-aee3-d01accf2d47b => Guest Inviter
729827e3-9c14-49f7-bb1b-9608f156bbb8 => Helpdesk Administrator
8ac3fc64-6eca-42ea-9e69-59f4c7b60eb2 => Hybrid Identity Administrator
45d8d3c5-c802-45c6-b32a-1d70b5e1e86e => Identity Governance Administrator
eb1f4a8d-243a-41f0-9fbd-c7cdf6c5ef7c => Insights Administrator
25df335f-86eb-4119-b717-0ff02de207e9 => Insights Analyst
31e939ad-9672-4796-9c2e-873181342d2d => Insights Business Leader
3a2c62db-5318-420d-8d74-23affee5d9d5 => Intune Administrator
2ea5ce4c-b2d8-4668-bd81-3680bd2d227a => IoT Device Administrator
74ef975b-6605-40af-a5d2-b9539d836353 => Kaizala Administrator
b5a8dcf3-09d5-43a9-a639-8e29ef291470 => Knowledge Administrator
744ec460-397e-42ad-a462-8b3f9747a02c => Knowledge Manager
4d6ac14f-3453-41d0-bef9-a3e0c569773a => License Administrator
59d46f88-662b-457b-bceb-5c3809e5908f => Lifecycle Workflows Administrator
ac16e43d-7b2d-40e0-ac05-243ff356ab5b => Message Center Privacy Reader
790c1fb9-7f7d-4f88-86a1-ef1f95c05c1b => Message Center Reader
1707125e-0aa2-4d4d-8655-a7c786c76a25 => Microsoft 365 Backup Administrator
8c8b803f-96e1-4129-9349-20738d9f9652 => Microsoft 365 Migration Administrator
ee67aa9c-e510-4759-b906-227085a7fd4d => Microsoft Graph Data Connect Administrator
1501b917-7653-4ff9-a4b5-203eaf33784f => Microsoft Hardware Warranty Administrator
281fe777-fb20-4fbb-b7a3-ccebce5b0d96 => Microsoft Hardware Warranty Specialist
d37c8bed-0711-4417-ba38-b4abe66ce4c2 => Network Administrator
2b745bdf-0803-4d80-aa65-822c4493daac => Office Apps Administrator
92ed04bf-c94a-4b82-9729-b799a7a4c178 => Organizational Branding Administrator
9d70768a-0cbc-4b4c-aea3-2e124b2477f4 => Organizational Data Source Administrator
749877fd-c267-4b82-94fd-cc50a0e4bff4 => Organizational Data Source Reader
e48398e2-f4bb-4074-8f31-4586725e205b => Organizational Messages Approver
507f53e4-4e52-4077-abd3-d2e1558b6ea2 => Organizational Messages Writer
966707d0-3269-4727-9be2-8c3a10f19b9d => Password Administrator
024906de-61e5-49c8-8572-40335f1e0e10 => People Administrator
af78dc32-cf4d-46f9-ba4e-4428526346b5 => Permissions Management Administrator
78b0ccd1-afc2-4f92-9116-b41aedd09592 => Places Administrator
11648597-926c-4cf3-9c36-bcebb0ba8dcc => Power Platform Administrator
644ef478-e28f-4e28-b9dc-3fdde9aa0b1f => Printer Administrator
e8cef6f1-e4bd-4ea8-bc07-4b8d950f4477 => Printer Technician
7be44c8a-adaf-4e2a-84d6-ab2649e08a13 => Privileged Authentication Administrator
e8611ab8-c189-46e8-94e1-60213ab1f814 => Privileged Role Administrator
3f04f91a-4ad7-4bd3-bcfa-49882ea1a88a => Purview Workload Content Administrator
e07494ad-1654-4dd2-922e-6f81a71bf00f => Purview Workload Content Reader
02d5655b-c1cf-4e5f-98da-5fb919085bf6 => Purview Workload Content Writer
4a5d8f65-41da-4de4-8968-e035b65339cf => Reports Reader
c0c46a03-c257-4f91-ab71-3c7e59c89d97 => Resource Policy Administrator
1dae4b79-8aea-40ab-9ad0-30d3ab1fa9c1 => Resource Policy Evaluator
311877b7-9a2e-4337-81c2-068a250eaa22 => Resource Policy Reader
0964bb5e-9bdb-4d7b-ac29-58e794862a40 => Search Administrator
8835291a-918c-4fd7-a9ce-faa49f0cf7d9 => Search Editor
5f2222b1-57c3-48ba-8ad5-d4759f1fde6f => Security Operator
5d6b6bb7-de71-4623-b4af-96380a352509 => Security Reader
f023fd81-a637-4b56-95fd-791ac0226033 => Service Support Administrator
f28a1f50-f6e7-4571-818b-6a12f2af6b6c => SharePoint Administrator
99009c4a-3b3f-4957-82a9-9d35e12db77e => SharePoint Advanced Management Administrator
9d3e04ba-3ee4-4d1b-a3a7-9aef423a09be => SharePoint Backup Administrator
1a7d78b6-429f-476b-b8eb-35fb715fffd4 => SharePoint Embedded Administrator
75941009-915a-4869-abe7-691bff18279e => Skype for Business Administrator
69091246-20e8-4a56-aa4d-066075b2a7a8 => Teams Administrator
baf37b3a-610e-45da-9e62-d9d1e5e8914b => Teams Communications Administrator
f70938a0-fc10-4177-9e90-2178f8765737 => Teams Communications Support Engineer
fcf91098-03e3-41a9-b5ba-6f0ec8188a12 => Teams Communications Support Specialist
3d762c5a-1b6c-493f-843e-55a3b42923d4 => Teams Devices Administrator
2fe872fb-daa8-4afc-8f6c-53c4565cfef4 => Teams External Collaboration Administrator
1076ac91-f3d9-41a7-a339-dcdf5f480acc => Teams Reader
aa38014f-0993-46e9-9b45-30501a20909d => Teams Telephony Administrator
112ca1a2-15ad-4102-995e-45b0bc479a6a => Tenant Creator
1981f584-96e9-4a6f-95b0-f522373f8fae => Tenant Governance Administrator
e0a4caa6-fe82-443f-b92f-d87341d17b2e => Tenant Governance Reader
b8e31d83-1534-480f-9b10-0338ded51b7e => Tenant Governance Relationship Administrator
124577f8-48ed-456a-839f-13b419002e33 => Tenant Governance Relationship Reader
75934031-6c7e-415a-99d7-48dbd49e875e => Usage Summary Reports Reader
fe930be7-5e62-47db-91af-98c3a49a38b1 => User Administrator
27460883-1df1-4691-b032-3b79643e5e63 => User Experience Success Manager
e300d9e7-4a2b-4295-9eff-f1c78b36cc98 => Virtual Visits Administrator
0ec3f692-38d6-4d14-9e69-0377ca7797ad => Viva Glint Tenant Administrator
92b086b3-e367-4ef2-b869-1de128fb986e => Viva Goals Administrator
87761b17-1ed2-4af3-9acd-92a150038160 => Viva Pulse Administrator
11451d60-acb2-45eb-a7d6-43d0f0125c13 => Windows 365 Administrator
32696413-001a-46ae-978c-ce0f6b3620d2 => Windows Update Deployment Administrator
810a2642-a034-447f-a5e8-41beaa378541 => Yammer Administrator
0000000a-0000-0000-c000-000000000000 => Microsoft Intune
00000003-0000-0000-c000-000000000000 => Microsoft Graph
00000006-0000-0ff1-ce00-000000000000 => Microsoft 365 portal
d29b2b05-8046-44ba-8758-1e26182fcf32 => Directory Synchronization Accounts
4ba39ca4-527c-499a-b93d-d9b492c50246 => Partner Tier1 Support
e00e864a-17c5-4a4b-9c06-f5b95a8d5bd8 => Partner Tier2 Support
9f06204d-73c1-4d4c-880a-6edb90606fd8 => Microsoft Entra Joined Device Local Administrator
10dae51f-b6af-4016-8d66-8c2a99b929b3 => Guest User
2af84b1e-32c8-42b7-82bc-daa82404023b => Restricted Guest User
a0b1b346-4d3e-4e8b-98f8-753987be4970 => User
de1e552d-db1d-4423-a619-566b625cdc84 => Microsoft Authenticator for Android
90a3ccdf-635c-4729-a248-9b709135078f => Microsoft Authenticator for iOS
d48179be-ec20-11d1-b6b8-00c04fa372a7 => FireWire storage devices (SBP2)
7ebefbc0-3200-11d2-b4c2-00a0c9697d07 => FireWire devices (IEC 61883)
c06ff265-ae09-48f0-812c-16753d7cba83 => FireWire audio and video devices (AVC)
6bdd1fc1-810f-11d0-bec7-08002be2092f => FireWire host controllers
'@

$script:InforcerKnownSids = ConvertTo-InforcerOrdinalMap @'
S-1-5-32-544 => Administrators
S-1-5-19 => Local Service
S-1-5-20 => Network Service
S-1-5-6 => Service
S-1-5-83-0 => Virtual machines
'@

# Graph and Exchange values that need other words than their own name.
$script:InforcerValueWords = ConvertTo-InforcerOrdinalMap @'
fido2 => Passkey or security key
windowsHelloForBusiness => Windows Hello for Business
x509CertificateMultiFactor => Certificate
deviceBasedPush => Phone sign-in with Microsoft Authenticator
password,microsoftAuthenticatorPush => Password and push message
password,softwareOath => Password and code from an app
password,hardwareOath => Password and code from a hardware token
temporaryAccessPassOneTime => Temporary code that works once
mfa => MFA
passwordChange => Password change
block => Block access
compliantDevice => Compliant device
domainJoinedDevice => Hybrid joined device
compliantApplication => App protection policy
MicrosoftAdminPortals => Microsoft admin portals
urn:user:registersecurityinfo => Registering security information
urn:user:registerdevice => Registering or joining a device
MoveToJmf => Move to Junk Email folder
all_users => All users
mobileAppsAndDesktopClients => Mobile and desktop apps
exchangeActiveSync => Exchange ActiveSync
deviceCodeFlow => Device code sign-in
authenticationTransfer => Passing a sign-in to another device
clientIpAddress => IP address
Microsoft.Exchange.MessagingPolicies.Rules.Tasks.FromScopePredicate => Checks where the sender is
Office365 => Office 365
iOS => iOS
macOS => macOS
android => Android
windows => Windows
ios => iOS
WW => Worldwide (WW)
Microsoft.Exchange.MessagingPolicies.Rules.Tasks.SentToScopePredicate => Checks where the recipient is
Microsoft.Exchange.MessagingPolicies.Rules.Tasks.ApplyHtmlDisclaimerAction => Adds a banner to the message
'@

# How a word in a property name is written.
$script:InforcerNameWords = ConvertTo-InforcerOrdinalMap @'
os => OS
pin => PIN
url => URL
urls => URLs
dlp => DLP
ad => AD
azure => Azure
otp => OTP
qr => QR
dmarc => DMARC
html => HTML
mfa => MFA
vpn => VPN
id => ID
ids => IDs
ios => iOS
eula => EULA
sms => SMS
spf => SPF
ip => IP
ips => IPs
ews => EWS
ime => IME
mip => MIP
ms => MS
acs => ACS
windows => Windows
android => Android
defender => Defender
teams => Teams
sharepoint => SharePoint
outlook => Outlook
yammer => Yammer
exchange => Exchange
microsoft => Microsoft
entra => Entra
onedrive => OneDrive
java => JavaScript
script => script
'@

# Property names that say too little when they are only split into words.
$script:InforcerSettingNames = ConvertTo-InforcerOrdinalMap @'
settings.defaultlabelid => Default label for documents
settings.outlookdefaultlabel => Default label for mail
settings.powerbidefaultlabelid => Default label for Power BI
settings.teamworkdefaultlabelid => Default label for Teams
settings.mandatory => A label is mandatory
settings.powerbimandatory => A label is mandatory in Power BI
settings.teamworkmandatory => A label is mandatory in Teams
settings.disablemandatoryinoutlook => No mandatory label in Outlook
settings.requiredowngradejustification => Ask why when someone lowers a label
settings.inheritlabelfromcontent => Mail takes over the label of an attachment
settings.color => Color
AdminAppConsent.reviewers => Who reviews requests for apps
DefUserRolePerms.defaultUserRolePermissions.allowedToCreateAgentIdentityBlueprints => Users can create agent identities
Fido2Config.isAttestationEnforced => Passkeys: check the make and model
Fido2Config.keyRestrictions.aaGuids => Passkeys: models on the list
Fido2Config.keyRestrictions.enforcementType => Passkeys: what the list does
Fido2Config.passkeyProfiles[].attestationEnforcement => {0}: check the make and model
Fido2Config.passkeyProfiles[].keyRestrictions.aaGuids => {0}: models on the list
Fido2Config.passkeyProfiles[].keyRestrictions.enforcementType => {0}: what the list does
Fido2Config.passkeyProfiles[].passkeyTypes => {0}: types of passkey
HardwareOathConfig.state => Hardware tokens
LocalAdministratorSettings.azureADJoin.localAdmins.enableGlobalAdmins => Global admins become local admin on joined devices
LocalAdministratorSettings.azureADJoin.localAdmins.registeringUsers.groups => Become local admin on devices they join: groups
LocalAdministratorSettings.azureADJoin.localAdmins.registeringUsers.users => Become local admin on devices they join: users
SystemPreferredAuthentication.excludeTargets => System-preferred MFA: left out
MSAuthenticatorConfig.isSoftwareOathEnabled => Codes in Microsoft Authenticator
PasskeyMigrationOptOut.optOutSettings.passkeyDynamicMigration => Opt out of the move to passkey profiles
TempPasswordConfig.isUsableOnce => Temporary Access Pass works only once
values[BannedPasswordList].value => Banned passwords
SystemPreferredAuthentication.includeTargets => System-preferred MFA: who
SystemPreferredAuthentication.state => System-preferred MFA
ActivityBasedTimeout.idleSessionSignOut.isEnabled => Sign out when idle
ActivityBasedTimeout.idleSessionSignOut.signOutAfterInSeconds => Sign out when idle: after
ActivityBasedTimeout.idleSessionSignOut.warnAfterInSeconds => Sign out when idle: warn after
OneDriveDeletedUserDefaultRetention.deletedUserPersonalSiteRetentionPeriodInDays => Keep OneDrive of a deleted user: days (default retention)
OneDriveRetention.deletedUserPersonalSiteRetentionPeriodInDays => Keep OneDrive of a deleted user: days
SharePointSiteCreationSettings.TenantDefaultTimeZoneId => Default time zone of new sites (ID)
UnmanagedOneDriveSyncRestriction.allowedDomainGuidsForSyncApp => Domains that may sync OneDrive (ID)
UnmanagedOneDriveSyncRestriction.isUnmanagedSyncAppForTenantRestricted => Sync OneDrive only on computers in listed domains
OrganizationTechnicalContact.technicalNotificationMails => Technical contact
ReportAnonymization.displayConcealedNames => Hide names in usage reports
scheduledActionsForRule => When a device becomes noncompliant
rtpEnabled => Real-time protection required
osMinimumVersion => Minimum OS version
bulkThreshold => Bulk mail threshold
notes => Notes
ActivityBasedAuthenticationTimeoutInterval => Sign out of Outlook on the web after
isBuiltIn => Scope tag is built in
'@

# Conditional Access properties, for the list policy by policy.
$script:InforcerConditionalAccessNames = ConvertTo-InforcerOrdinalMap @'
state => State
conditions.users => Users and exclusions
conditions.users.includeUsers => Users
conditions.users.excludeUsers => Users left out
conditions.users.includeGroups => Groups
conditions.users.excludeGroups => Groups left out
conditions.users.includeRoles => Admin roles
conditions.users.excludeRoles => Admin roles left out
conditions.users.includeGuestsOrExternalUsers.guestOrExternalUserTypes => Guests
conditions.users.includeGuestsOrExternalUsers.externalTenants.membershipKind => Guests, from which organizations
conditions.users.excludeGuestsOrExternalUsers.guestOrExternalUserTypes => Guests left out
conditions.users.excludeGuestsOrExternalUsers.externalTenants.membershipKind => Guests left out, from which organizations
conditions.locations.includeLocations => Locations
conditions.locations.excludeLocations => Locations left out
conditions.applications.includeApplications => Apps
conditions.applications.excludeApplications => Apps left out
conditions.applications.includeUserActions => User action
conditions.clientAppTypes => Client apps
conditions.platforms.includePlatforms => Platforms
conditions.platforms.excludePlatforms => Platforms left out
conditions.signInRiskLevels => Sign-in risk
conditions.userRiskLevels => User risk
conditions.devices.deviceFilter.mode => Device filter: mode
conditions.devices.deviceFilter.rule => Device filter: rule
conditions.authenticationFlows.transferMethods => Sign-in flow
grantControls.builtInControls => Asks for
grantControls.operator => More than one demand
grantControls.authenticationStrength.allowedCombinations => Accepted MFA methods
grantControls.authenticationStrength.displayName => Authentication strength
grantControls.authenticationStrength.requirementsSatisfied => Counts as
sessionControls.persistentBrowser.isEnabled => Remember the browser: rule active
sessionControls.persistentBrowser.mode => Remember the browser
sessionControls.signInFrequency.isEnabled => Sign in again: rule active
sessionControls.signInFrequency.value => Sign in again: after
sessionControls.signInFrequency.type => Sign in again: unit
sessionControls.signInFrequency.frequencyInterval => Sign in again: how
sessionControls.signInFrequency.authenticationType => Sign in again: with
sessionControls.applicationEnforcedRestrictions.isEnabled => Limits set in the app itself
sessionControls.secureSignInSession.isEnabled => Sign-in tied to the device
'@

function Initialize-InforcerOptionLabel {
    # Option ID to label, and the labels long enough to hold an explanation. Built once per loaded catalog.
    if ($script:InforcerOptionLabel -and [object]::ReferenceEquals($script:InforcerOptionLabelSource, $script:InforcerSettingsCatalog)) { return }
    $script:InforcerOptionLabel = @{}; $script:InforcerLongLabel = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
    $script:InforcerOptionLabelSource = $script:InforcerSettingsCatalog
    if (-not $script:InforcerSettingsCatalog) { return }
    foreach ($entry in $script:InforcerSettingsCatalog.Values) {
        foreach ($option in $entry.Options.GetEnumerator()) {
            $script:InforcerOptionLabel[$option.Key] = $option.Value
            if ("$($option.Value)".Length -gt 60) { [void]$script:InforcerLongLabel.Add($option.Value) }
        }
    }
}

function Get-InforcerSettingLeafId {
    # The settingDefinitionId at the end of a path such as 'group[name]/setting' or 'setting[sha256:...]'.
    param([string]$Id)
    $leaf = if ($Id.Contains(']/')) { ($Id -split '\]/')[-1].Split('/')[-1] } else { $Id -replace '\[[^\]]*\]$', '' }
    ($leaf -replace '\[[^\[\]]*\]$', '').ToLowerInvariant()
}

function Get-InforcerCatalogEntry {
    param([string]$Id)
    if (-not $script:InforcerSettingsCatalog) { return $null }
    $entry = $script:InforcerSettingsCatalog[(Get-InforcerSettingLeafId $Id)]
    if ($entry) { $entry } else { $script:InforcerSettingsCatalog[$Id] }
}

function Get-InforcerCategoryPath {
    # The catalog topics a setting sits under, without the levels that say nothing.
    param([string]$Id)
    $parts = [System.Collections.Generic.List[string]]::new(); $previous = $null
    foreach ($part in "$((Get-InforcerCatalogEntry $Id).CategoryName)" -split ' > ') {
        if ($part -and $part -cne $previous -and $part -cne 'Administrative Templates') { $parts.Add($part) }
        $previous = $part
    }
    , [string[]]$parts
}

function ConvertTo-InforcerWords {
    # 'signInFrequency' to 'Sign in frequency'.
    param([string]$Text)
    $words = foreach ($match in [regex]::Matches($Text, '[A-Z]+(?=[A-Z][a-z])|[A-Z]?[a-z]+|[A-Z]+|\d+(?:x\d+)?')) {
        $word = $match.Value.ToLowerInvariant(); if ($script:InforcerNameWords.ContainsKey($word)) { $script:InforcerNameWords[$word] } else { $word }
    }
    $result = ($words -join ' ').Replace('JavaScript script', 'JavaScript').Replace('one drive', 'OneDrive').Replace('open ID', 'open')
    if (-not $result -or $result.StartsWith('iOS', [System.StringComparison]::Ordinal)) { return $result }
    $result.Substring(0, 1).ToUpperInvariant() + $result.Substring(1)
}

function Get-InforcerSettingLabel {
    # The name of a setting as the report shows it. $Record: Type, Name.
    param($Record)
    $name = "$($Record.Name)"
    if ($script:InforcerSettingNames.ContainsKey($name)) { return $script:InforcerSettingNames[$name] }
    # A name in brackets is chosen by the administrator: the word list has the rest, {0} is the name.
    if ($name -match '\[([^\]]+)\]') { $general = $name.Replace($Matches[0], '[]'); if ($script:InforcerSettingNames.ContainsKey($general)) { return $script:InforcerSettingNames[$general] -f $Matches[1] } }
    if ($name -match '^customRules\[(.+)\]\.(\w+)$') { return "Custom rule: $($Matches[1])$(if ($Matches[2] -eq 'message') { ', message' })" }
    if ($Record.Type -eq 'Intune Configuration Policies') { $label = $name.Trim().TrimEnd(':').Trim(); return $(if ($label) { $label } else { $name }) }
    if ($name -cmatch '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12} / (.+)$') {
        # Entra group settings: '<template id> / values[Name].value'
        $rest = $Matches[2]; return ConvertTo-InforcerWords $(if ($rest -match '\[(\w+)\]') { $Matches[1] } else { $rest })
    }
    if ($name -match '^approvedKeyboards\[(.+)\]\.value') { return "Approved keyboard: $($Matches[1])" }
    if ($name.Contains(' / ')) { $item, $rest = $name -split ' / ', 2; return "$item$(if ($rest -cne 'policyValue') { ": $(ConvertTo-InforcerWords $rest)" })" }
    if ($Record.Type -in $script:InforcerEntryPolicyTypes) { $name = $name -creplace '^[A-Z]\w+\.(?=.)', '' }   # the entry is the heading above the setting
    $prefix = ''; $short = $name -creplace '^rules\[(.+?)\]\.', ''
    if ($short -cne $name) { $prefix = 'Rule: ' }
    $parts = @([regex]::Split($short, '\.(?![^\[]*\])') | ForEach-Object { ConvertTo-InforcerWords ($_ -replace '\W', ' ') })
    if ($parts.Count -gt 1 -and $parts[0] -cin 'Settings', 'Installation schedule', 'Feature settings', 'Interpreted settings', 'Intelligent detections', 'Windows license verification') { $parts = @($parts | Select-Object -Skip 1) }
    $label = $prefix + $parts[0]
    foreach ($part in @($parts | Select-Object -Skip 1)) { $label += ': ' + $(if ($part.Length -gt 1 -and [char]::IsLower($part[1])) { $part.Substring(0, 1).ToLowerInvariant() + $part.Substring(1) } else { $part }) }
    if ($label) { $label } else { $name }
}

function ConvertFrom-InforcerCanonicalValue {
    # Reads the text Get-InforcerCanonicalValue writes ('[{a=1; b=[x, y]}]') back into lists and objects.
    # Other text ends with $At past the end. No throw: also a caught one lands in the -ErrorVariable of the caller.
    param([string]$Text, [ref]$At, [string]$End)
    if ($At.Value -lt $Text.Length -and $Text[$At.Value] -eq '[') {
        $At.Value++; $list = [System.Collections.Generic.List[object]]::new()
        while ($Text[$At.Value] -ne ']') {
            $list.Add((ConvertFrom-InforcerCanonicalValue $Text $At ', '))
            if ($At.Value -ge $Text.Length -or $Text[$At.Value] -eq '}') { $At.Value = [int]::MaxValue; return }   # text with loose brackets: without this the loop never ends
            if ([string]::CompareOrdinal($Text, $At.Value, ', ', 0, 2) -eq 0) { $At.Value += 2 }
        }
        $At.Value++; return , $list
    }
    if ($At.Value -lt $Text.Length -and $Text[$At.Value] -eq '{') {
        $At.Value++; $map = [ordered]@{}
        while ($Text[$At.Value] -ne '}') {
            $equals = $Text.IndexOf('=', $At.Value); if ($equals -lt 0) { $At.Value = [int]::MaxValue; return }
            $key = $Text.Substring($At.Value, $equals - $At.Value); $At.Value = $equals + 1
            $map[$key] = ConvertFrom-InforcerCanonicalValue $Text $At '; '
            if ($At.Value -ge $Text.Length -or $Text[$At.Value] -eq ']') { $At.Value = [int]::MaxValue; return }
            if ([string]::CompareOrdinal($Text, $At.Value, '; ', 0, 2) -eq 0) { $At.Value += 2 }
        }
        $At.Value++; return $map
    }
    $out = [System.Text.StringBuilder]::new()
    while ($At.Value -lt $Text.Length -and $Text[$At.Value] -notin ']', '}' -and -not ($End -and [string]::CompareOrdinal($Text, $At.Value, $End, 0, 2) -eq 0)) {
        if ($Text[$At.Value] -ne '\') { [void]$out.Append($Text[$At.Value]); $At.Value++; continue }
        $run = 0; while ($At.Value -lt $Text.Length -and $Text[$At.Value] -eq '\') { $run++; $At.Value++ }
        $next = if ($At.Value -lt $Text.Length) { $Text[$At.Value] }
        # Backslashes only mean something in front of a separator or bracket: there they are doubled, and an odd one keeps it as text.
        if (-not $End -or -not ($next -in '[', ']', '{', '}' -or ($next -in ',', ';' -and $At.Value + 1 -lt $Text.Length -and $Text[$At.Value + 1] -eq ' '))) { [void]$out.Append('\', $run); continue }
        [void]$out.Append('\', [math]::Floor($run / 2)); if ($run % 2) { [void]$out.Append($next); $At.Value++ }
    }
    $out.ToString()
}

function ConvertTo-InforcerDurationText {
    # 'PT8H' or '1.02:00:00' in words, or nothing when it is not a duration.
    param([string]$Text)
    $units = 'day', 'hour', 'minute', 'second'
    if ($Text -cne 'P' -and $Text -cmatch '^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$') { $skipZero = $false }
    elseif ($Text -match '^(?:(\d+)\.)?(\d\d):(\d\d):(\d\d)$') { $skipZero = $true }
    else { return $null }
    $parts = for ($i = 0; $i -lt 4; $i++) { if ($Matches[$i + 1] -and -not ($skipZero -and [int]$Matches[$i + 1] -eq 0)) { $n = [int]$Matches[$i + 1]; "$n $($units[$i])$(if ($n -ne 1) { 's' })" } }
    $result = $parts -join ' '
    if ($skipZero) { if ($result) { $result } else { '0' } } elseif ($result -eq '0 seconds') { 'Never (0)' } else { $result }
}

function ConvertTo-InforcerValueText {
    # One value in words.
    param([string]$Value)
    if ($script:InforcerValueWords.ContainsKey($Value)) { return $script:InforcerValueWords[$Value] }
    if ($Value -ceq 'true') { return 'Yes' }; if ($Value -ceq 'false') { return 'No' }
    $id = $Value.ToLowerInvariant().Trim('{', '}'); if ($script:InforcerKnownIds.ContainsKey($id)) { return $script:InforcerKnownIds[$id] }
    if ($Value -cmatch '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$') { return "ID $Value" }
    $duration = ConvertTo-InforcerDurationText $Value; if ($duration) { return $duration }
    if (-not $Value.EndsWith('Policy', [System.StringComparison]::Ordinal)) {
        if ($Value -cmatch '^[a-z][a-z]*([A-Z][a-z]*)+$' -or ($Value -cmatch '^([A-Z][a-z]+){2,}$' -and $Value -cnotmatch '^(SharePoint|OneDrive|YouTube|SwiftKey|PowerPoint|OneNote)')) { return ConvertTo-InforcerWords $Value }
    }
    if ($Value -cmatch '^[a-z]+$') { return $Value.Substring(0, 1).ToUpperInvariant() + $Value.Substring(1) }
    $Value
}

function ConvertTo-InforcerFlatText {
    # Lines of text for a nested value.
    param($Value)
    if ($Value -is [System.Management.Automation.PSCustomObject]) { $map = [ordered]@{}; foreach ($p in $Value.PSObject.Properties) { $map[$p.Name] = $p.Value }; $Value = $map }
    if ($Value -is [System.Collections.IDictionary]) {
        if ($Value.Contains('settingDefinitionId')) {
            $id = "$($Value['settingDefinitionId'])".ToLowerInvariant(); $name = $(if ($script:InforcerSettingsCatalog) { $script:InforcerSettingsCatalog[$id].DisplayName }); if (-not $name) { $name = $id.Split('_')[-1] }
            foreach ($key in 'choiceSettingValue', 'simpleSettingValue') {
                if ($Value[$key] -is [System.Collections.IDictionary]) {
                    $text = "$($Value[$key]['value'])"; $label = $script:InforcerOptionLabel[$text]; "$($name): $($(if ($label) { $label } else { $text }).Replace('_', ' '))"
                    foreach ($child in @($Value[$key]['children'])) { if ($child) { ConvertTo-InforcerFlatText $child } }
                    return
                }
            }
            $name; foreach ($child in @($Value.Values)) { if ($child -is [System.Collections.IDictionary] -or $child -is [System.Collections.IList]) { ConvertTo-InforcerFlatText $child } }
            return
        }
        if ($Value.Contains('children') -and -not @($Value.Keys | Where-Object { $_ -notin 'children', 'settingValueTemplateReference', '@odata.type' }).Count) { foreach ($child in $Value['children']) { ConvertTo-InforcerFlatText $child }; return }
        if ($Value.Contains('cidrAddress')) { return "$($Value['cidrAddress'])" }
        if ($Value.Contains('LocaleKey')) { return "$(ConvertTo-InforcerWords $Value['LocaleKey']): $(@($Value['Settings'] | ForEach-Object { if ($_ -is [System.Collections.IDictionary]) { $_['Value'] } else { $_.Value } }) -join ' / ')" }
        return (@(foreach ($key in $Value.Keys) {
                    $v = $Value[$key]; if ("$key".StartsWith('@') -or $null -eq $v -or ($v -is [string] -and $v -cin 'null', '') -or ($v -isnot [string] -and $v -is [System.Collections.ICollection] -and -not $v.Count)) { continue }
                    "$(ConvertTo-InforcerWords $key): $(if ($v -is [string] -or $v -is [ValueType]) { ConvertTo-InforcerValueText "$v" } else { @(ConvertTo-InforcerFlatText $v) -join '; ' })"
                }) -join ', ')
    }
    if ($Value -isnot [string] -and $Value -is [System.Collections.IEnumerable]) { foreach ($item in $Value) { ConvertTo-InforcerFlatText $item }; return }
    ConvertTo-InforcerValueText "$Value"
}

function ConvertTo-InforcerSidText {
    # An Entra account or group is written as a SID: the four numbers are its object ID.
    param([string]$Sid)
    if ($Sid -match '^S-1-12-1-(\d+)-(\d+)-(\d+)-(\d+)$') {
        $bytes = [byte[]]@(foreach ($i in 1..4) { [System.BitConverter]::GetBytes([uint32]$Matches[$i]) })
        return "Account or group with ID $([guid]::new($bytes)), to be checked"
    }
    if ($script:InforcerKnownSids.ContainsKey($Sid)) { $script:InforcerKnownSids[$Sid] } else { $Sid }
}

function Format-InforcerSettingValue {
    <#
    .SYNOPSIS
        The values of a setting as lines of readable text (Private helper).
    .DESCRIPTION
        Nothing is cut off. A value no rule knows is returned as it is.
    .PARAMETER Record
        The setting: Type, Name and Id.
    .PARAMETER Values
        The raw values or catalog labels.
    .OUTPUTS
        System.String, one per line.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)]$Record, [AllowNull()][AllowEmptyCollection()][object[]]$Values)
    # One odd value, such as a number too large to read or text full of brackets, must not end the comparison.
    foreach ($raw in $Values) { try { $lines = @(ConvertTo-InforcerValueLine -Record $Record -Values @($raw)); $lines } catch { "$raw" } }
}

function ConvertTo-InforcerValueLine {
    # The rules behind Format-InforcerSettingValue.
    param($Record, [object[]]$Values)
    $catalog = $Record.Type -eq 'Intune Configuration Policies'; $id = "$($Record.Id)"; $name = "$($Record.Name)"
    $list = { param($t) $t.Trim('[', ']') -split ', ' }
    foreach ($raw in $Values) {
        $v = "$raw"
        if ($id -match 'defender_schedule(quick)?scantime$' -and $v -match '^\d+$') { '{0:00}:{1:00}' -f [math]::Floor([int]$v / 60), ([int]$v % 60); continue }
        if ($v -cmatch '^sha256:\w+ \((\d+) characters\)$') { "The content of a file ($(([int]$Matches[1]).ToString('N0', [cultureinfo]::InvariantCulture)) characters). It cannot be shown here."; continue }
        if ($id -ceq 'AdminAppConsent.reviewers') { foreach ($m in [regex]::Matches($v, "eq '([0-9a-f-]+)'")) { $role = $m.Groups[1].Value; if ($script:InforcerKnownIds.ContainsKey($role)) { $script:InforcerKnownIds[$role] } else { "To be checked: role $role" } }; continue }
        if ($id.EndsWith('deviceFilter.rule')) {
            if ($v -ceq 'device.isCompliant -eq True -and device.deviceOwnership -eq "Company"') { 'Compliant devices that belong to the company' }
            elseif ($v -ceq 'device.systemLabels -contains "CloudPC" -and device.trustType -eq "AzureAD"') { 'Cloud PCs that are joined to Entra ID' } else { $v }
            continue
        }
        if ($id -ceq 'grantControls.operator') { if ($v -ceq 'OR') { 'One of them is enough' } elseif ($v -ceq 'AND') { 'All of them' } else { $v }; continue }
        if ($id.EndsWith('aaGuids')) { foreach ($x in & $list $v) { if ($script:InforcerKnownIds.ContainsKey($x)) { $script:InforcerKnownIds[$x] } else { "To be checked: passkey model with ID $x" } }; continue }
        if ($id.EndsWith('fileTypes')) { & $list $v; continue }
        if ($id.EndsWith('keyRestrictions.enforcementType')) { if ($v -ceq 'block') { 'Block the models on the list' } elseif ($v -ceq 'allow') { 'Allow only the models on the list' } else { $v }; continue }
        if ($v -cin 'deviceBound,synced', 'deviceBound') { 'Bound to one device'; if ($v -cne 'deviceBound') { 'Synced between devices' }; continue }
        if ($id -ceq 'scheduledActionsForRule' -and $v -match 'gracePeriodHours=(\d+)') {
            $when = { param($Hours) if ([int]$Hours) { "After $Hours hours" } else { 'Right away' } }
            $actions = [regex]::Matches($v, 'actionType=(\w+)(?:; gracePeriodHours=(\d+))?(?:; notificationMessageCCList=\[[^\]]*\])?(?:; notificationTemplateId=([0-9a-fA-F-]+))?')
            if ($actions.Count -lt 2) { & $when $Matches[1]; continue }
            foreach ($m in $actions) { $message = $m.Groups[3].Value; "$(ConvertTo-InforcerValueText $m.Groups[1].Value): $((& $when $m.Groups[2].Value).ToLowerInvariant())$(if ($message -and $message -ne [guid]::Empty.Guid) { " (message $message)" })" }
            continue
        }
        if ($id.Contains('InSeconds') -and $v -match '^\d+$') { $seconds = [long]$v; if ($seconds % 60) { "$seconds seconds" } else { "$($seconds / 60) minutes" }; continue }
        try {
            if ($id.EndsWith('advancedRule')) { "The same rule in full: $(@((ConvertFrom-Json $v -Depth 100).Condition.SubConditions | ForEach-Object { $_.Value.name }) -join ', ')"; continue }
            if ($id.EndsWith('contentContainsSensitiveInformation')) {
                $at = [ref]0; $groups = ConvertFrom-InforcerCanonicalValue $v $at ''; if ($at.Value -ne $v.Length -or $groups[0] -is [string]) { $v; continue }
                foreach ($group in $groups) { $k = @{}; foreach ($pair in $group) { $k[$pair['_key']] = $pair['_value'] }; "$($k.name): $($k.mincount) to $($k.maxcount) times, $("$($k.confidencelevel)".ToLowerInvariant()) confidence" }
                continue
            }
        } catch { $v; continue }
        if ($v.Contains('<table')) { ([regex]::Replace($v, '(?s)<!--.*?-->|<[^>]+>', ' ') -replace '\s+', ' ').Trim(); continue }
        if ($v.Contains('{google:') -or $v.StartsWith('{{')) { $v; continue }
        if ($v.Contains('S-1-')) { foreach ($x in & $list $v) { ConvertTo-InforcerSidText $x.Trim('*', ' ') }; continue }
        $label = $script:InforcerOptionLabel[$v.Trim('[', ']')]; if ($label) { $label; continue }
        if ($v -match '^[\[{]' -and $v -match '[\]}]$' -and $name -cne 'Regex') {
            if ($v -cmatch '^\[(\{[0-9a-fA-F-]+\}(, )?)+\]$') { foreach ($m in [regex]::Matches($v, '\{[0-9a-fA-F-]+\}')) { ConvertTo-InforcerValueText $m.Value }; continue }
            $parsed = $null; $ok = $false
            if ($v -match '^[\[{\s]+"') { try { $parsed = ConvertFrom-Json $v -Depth 100 -NoEnumerate -ErrorAction Stop; $ok = $true } catch { Write-Verbose "Not JSON: $v" } }   # only text with quotes can be JSON
            if (-not $ok) { $at = [ref]0; $parsed = ConvertFrom-InforcerCanonicalValue $v $at ''; $ok = $at.Value -eq $v.Length
                if ($ok -and $parsed -is [System.Collections.IList]) { for ($i = 0; $i -lt $parsed.Count; $i++) { if ($parsed[$i] -is [string] -and $parsed[$i] -match '^\s*\{\s*"') { try { $parsed[$i] = ConvertFrom-Json $parsed[$i] -Depth 100 -ErrorAction Stop } catch { Write-Verbose "Not JSON: $($parsed[$i])" } } } }   # a list of JSON texts
            }
            if ($ok) {
                $lines = if ($catalog -and -not $v.Contains('{')) { @($parsed | ForEach-Object { if ("$_" -cmatch '^[0-9a-f-]{36}$') { ConvertTo-InforcerValueText "$_" } else { "$_" } }) } else { @(ConvertTo-InforcerFlatText $parsed) }
                $lines = @($lines | Where-Object { $_ }); if ($lines.Count) { $lines } else { 'Empty list' }
                continue
            }
        }
        if (-not $v) { '(empty)' } elseif ($catalog -and $v -cnotmatch '^[0-9a-f-]{36}$') { $v } else { ConvertTo-InforcerValueText $v }
    }
}
