# Changelog

All notable changes to this project will be documented in this file.

The format follows [Conventional Commits](https://www.conventionalcommits.org/) and [Semantic Versioning](https://semver.org/): a new feature or capability bumps MINOR, a bug fix or performance change that leaves the public surface alone bumps PATCH, and docs/tests/chore-only commits don't bump. While the module is pre-1.0 a breaking change also bumps MINOR and is called out under a **Breaking Changes** heading — 1.0.0 is reserved for the point the public surface is declared stable, after which breaking changes bump MAJOR. There is intentionally no `[Unreleased]` section — every entry is dated at ship time.

## [1.5.0] - 2026-12-23

### Changed

- **`Compare-InforcerEnvironments` has a new comparison and a new report.** It compares every product, not only Intune and Defender, and finds a setting whatever the policy is called or whichever policy holds it. The page shows every difference per product, Conditional Access by topic, scripts side by side with the changed lines marked, custom compliance policies rule by rule, and per policy type the settings that are deprecated or set more than once.
- **The alignment score is a different number than before.** It is now the part of all settings, in every product, that is the same on both sides. Do not compare it with a score from an earlier version. When nothing could be compared there is no score instead of 100%.
- The hashtable you get without `-OutputPath` keeps its form (`AlignmentScore`, `TotalItems`, `Counters`, `Products` with `ComparisonRows`), with the new numbers and all products. `Complete` and `Notes` are new: whether everything could be read, and what was left out. `ManualReview` now only holds settings that are set more than once and what is not in the data: scripts and compliance policies are compared like everything else. `DuplicatePolicies`, `ItemType` of a row and `HasDeprecated` of a review entry are gone.

### Features

- **`Get-InforcerBaselinePolicies`** gets every policy in a baseline with its settings, for your own baselines and those shared with you. With `-OutputPath` it saves them as a dated backup. Needs an API client.
- **`Compare-InforcerEnvironments`** can compare your own and shared baselines directly, and saved backups with `-SourceBackupPath` and `-DestinationBackupPath`. With an API client, a baseline without a tenant is now read from inforcer's stored copy instead of its owner tenant.
- **`Compare-InforcerEnvironments -Migration`** is for moving from one baseline to another: the page also says what a Conditional Access change means and what to do.
- **`Compare-InforcerEnvironments -AgentFile`** writes the same comparison as JSON, for a script or AI agent. Scripts and very long values are in it as a hash, not as text; the rules of a custom compliance policy are readable.
- **`Compare-InforcerEnvironments -FetchGraphData`** now also names the groups, users, roles and apps in Conditional Access policies, so the same group in two tenants counts as the same.
- **Baseline migration skill** (`skills/baseline-migration`): lets an AI agent run the comparison and help you decide.

### Bug Fixes

- **`Compare-InforcerEnvironments -FetchGraphData`** never added the rules of custom compliance policies.
- **`Compare-InforcerEnvironments`**: a policy type inforcer could not read in one tenant is now left out on both sides. Before, the policies of the other tenant counted as extra.
- **`Compare-InforcerEnvironments`, `Export-InforcerTenantDocumentation`, `Invoke-InforcerAssessment`**: an output folder with square brackets in its name, such as `reports [2026]`, now works.
- **`Export-InforcerTenantDocumentation -FetchGraphData`** could name the Microsoft Defender for Endpoint app "Windows Sign In".
- **`Export-InforcerTenantDocumentation`, `Compare-InforcerEnvironments`**: setting names no longer depend on the language of your system.

## [1.4.0] - 2026-12-17

### Features

- **`Get-InforcerPolicySnapshot`** searches policies across tenants by type, product, category, policy tag, baseline tag or baseline, and shows each policy's tags and the baselines it belongs to. It reads inforcer's stored copy, so it is faster than `Get-InforcerTenantPolicies`, also returns Intune policies, and with `-IncludePolicyData` each policy's settings. Needs an API client (client credentials, v1) with the Backup & Restore permission; with an API key it stops with `RequiresApiClient`.
- **`Get-InforcerSharePointSite`** lists a tenant's SharePoint sites and OneDrives as inforcer last scanned them: type, storage, external sharing, and counts of permission exceptions, sharing links (also those anyone can use), guests and people with access. Filter by text or site type. Needs an API client; OneDrives only with the OneDrive view permission, otherwise a warning says they were left out.

## [1.3.1] - 2026-12-16

### Bug Fixes

- **`Get-InforcerTdrThreat`, `Get-InforcerUser` and `Get-InforcerGroup`** (list and search): an API error now reaches `-ErrorVariable`, once. Before, it only showed on screen.

### Documentation

- **`New-InforcerUser`** and **`Set-InforcerUser`**: `Get-InforcerUser` now shows a change within seconds. inforcer no longer keeps API answers for up to five minutes, so the help no longer warns about it.

## [1.3.0] - 2026-12-03

Read threats and their logs and manage auto-containment with an API client (client credentials, v1). These cmdlets need inforcer's v1 threat detection and response operations; with an API key they stop with `RequiresApiClient`.

### Features

- **`Get-InforcerTdrThreat`** and **`Get-InforcerTdrIndicator`** read inforcer's threat detection and response: threats with their AI summary and indicators, and indicators over any date range.
- **`Get-InforcerTdrLog`** searches the sign-in and audit log events inforcer collected from a tenant, up to 30 days back: interactive and non-interactive user sign-ins, service principal sign-ins, directory audits and Microsoft 365 audit events.
- **`Get-InforcerTdrAutoContainment`** and **`Set-InforcerTdrAutoContainment`** read and change a tenant's auto-containment: whether inforcer may act on threats by itself, at which severity, with which actions and on which accounts. Changing it asks for confirmation.

## [1.2.2] - 2026-12-03

### Bug Fixes

- **`Invoke-InforcerReport` says which tenant a report run left out, and why**, with a warning per tenant (API client only). Before, a missing tenant was not mentioned. `Get-InforcerReportRun` shows the same list as `failedTenants` on each run.
- **`Get-InforcerReportRun -Wait` returns a finished run that has no outputs** instead of saying it was not found, while the run list has not caught up yet.

## [1.2.1] - 2026-11-26

### Removed

- **`Get-InforcerUser -IncludeMessageTrace`** is withdrawn. Scripts that pass it stop with a parameter error; remove the parameter.

## [1.2.0] - 2026-11-26

Manage users, groups and mailboxes with an API client (client credentials, v1). These cmdlets need inforcer's v1 user, group and mailbox operations; with an API key they stop with `RequiresApiClient`.

### Features

- **`New-InforcerUser`** creates a Microsoft Entra user.
- **`Set-InforcerUser`** changes a user in one call: profile, manager, sign-in, user type, licences, groups, password reset, sign-out, sign-in methods (one, or all to reset MFA), a Temporary Access Pass, and the Exchange Online mailbox (shared or user, archive, address lists, email addresses, automatic replies, forwarding, permissions, calendar sharing, mail groups, inbox rules, mail apps). Steps run in a fixed order; when one fails, the error says which were done and which were not. Supports `-WhatIf`.
- **`Set-InforcerGroup`** adds and removes up to 20 members of a group in one call.
- **`Get-InforcerUser -UserId`** can add the user's sign-in methods (`-IncludeAuthenticationMethods`), mailbox with its replies, permissions, calendar sharing, mail groups and inbox rules (`-IncludeMailbox`), and the last 10 days of mail they sent and received (`-IncludeMessageTrace`).
- **`Get-InforcerTenant -IncludeSubscriptions`** lists a tenant's licences with their free seats.
- **A write that Microsoft Entra refuses because another change is still being applied (HTTP 409) is retried**, twice, after 8 and 16 seconds.

### Bug Fixes

- **An id of `.` or `..` is refused** in every cmdlet that puts an id in a request path, also when written as `%2e%2e`, so it can no longer reach another route.
- **`Get-InforcerAuditEvent` sends correct dates on every regional setting.** With a Thai calendar the year was 543 too high, and with a Finnish or Danish time format the time was written with dots.

## [1.1.0] - 2026-11-16

### Features

- **`Export-InforcerTenantDocumentation -Baseline` takes several baselines** and reads the tenant once. The policy list is the slow call (20 to 40 s on a large tenant) and every `-Baseline` call used to repeat it; a baseline's membership takes a fraction of a second. Without `-OutputPath` it returns one DocModel per baseline; with a directory it writes one `{TenantName}-{Baseline}-Documentation` file per baseline (a single baseline keeps the old `{TenantName}-Documentation` name; two baseline names that make the same file name get `-2`). A baseline that does not resolve is a `BaselineFilterFailed` error and the others are still exported. A file `-OutputPath` with several baselines is refused (`OutputPathIsFileForSeveralBaselines`). Measured on the inforcer Blueprint Library: 22 baselines in 48 s, previously about 34 minutes. Graph names (`-FetchGraphData`) and the Settings Catalog are resolved once for all of them.

### Bug Fixes

Found by reading every per-baseline document of the inforcer Blueprint Library.

- **Settings nested more than two objects deep rendered as empty rows.** Below two levels an object fell through to `ToString()`, which is empty for a `PSCustomObject`. Conditional Access device filter rules, guest and external user types and Entra's passkey migration opt-out showed nothing. The limit is now 10 and exists only to stop runaway recursion.
- **A setting stored as a dotted `@odata.type` was dropped.** Entra's device registration setting is `azureADRegistration.allowedToRegister.@odata.type = #microsoft.graph.allDeviceRegistrationMembership`, so "Users may register their devices" showed no setting. A dotted path ending in `@odata.type` is now rendered as that setting ("All Device Registration Membership"). Every other `@odata` key is still skipped.
- **List items showed only "N items".** An item without a display name or name was dropped, and the fields of named items were never shown, so an authentication method's Include Targets read "1 items" and nothing else. Each item now lists its fields ("Item 1", Target Type group, ID all_users). A single-field item is one row, and an id is never used as a label, so it stays a value that Graph resolution can reach. Objects, lists and encoded payloads inside an item render like any other setting, and an item's description is kept. A list and an item label with fields under it are headers, so `Compare-InforcerEnvironments` keeps them in the setting path. A field with the same value on every item of a list is shown once, under "All items", and a field that repeats the item's label is left out: Defender's custom indicators (492 Shadow AI domains) would otherwise repeat twelve identical fields per domain, about 8,400 rows for one policy, where it is now about 2,000. A field goes under "All items" only when every item has it with that value, and `Compare-InforcerEnvironments` keeps every item's own fields, so one changed item never moves the rest. A MAM app is one row again, labelled by its package id.
- **The HTML hid section headers.** With "hide empty" on (the default), a header row with no value was hidden like an empty setting, so the rows under it lost their context. Headers now stay visible.
- **Authentication strength combinations fell apart.** `allowedCombinations` items such as `password,softwareOath` were joined with commas and split again, giving "…, password, Software OATH Token, password, …". A list whose items contain a comma is now joined with `; `, and each combination reads "Password + Software OATH Token".

## [1.0.1] - 2026-11-16

### Bug Fixes

- **`Export-InforcerTenantDocumentation -Baseline` documents exactly the baseline's policies.** Membership was matched by pooling every baseline policy's name, so any tenant policy sharing a name came along: on the inforcer Blueprint Library, MAM Core exported all three Microsoft MAM data protection levels (7 policies for 3), MacOS Core 53 for 45 and Windows Core 60 for 57. Each baseline policy is now resolved on its own: by id first (on the beta API also `matchingSubjectPolicies[].subjectPolicyGuid`, the tenant's own copy), by name only when no id matches. A same-named policy whose product, category or description differs is a different policy and is not used in its place, and one that still matches several is left out. Both cases are named in a warning. `Compare-InforcerEnvironments -SourceBaselineId` uses the same matching.
- **A `-Baseline` that does not resolve is an error, not the whole tenant.** A baseline with no policies in its alignment data, or one whose alignment could not be read, used to print "Exporting all policies." and document every policy in the tenant under the baseline's name. An unknown baseline name threw a raw exception. All three are now a `BaselineFilterFailed` error naming the reason, and nothing is exported.
  - **Migration.** A script that relied on the fallback to export the whole tenant should drop `-Baseline`. With `-ErrorAction Stop` the call now stops instead of writing a file.
- **Name/value settings keep their value.** Entra directory setting templates such as Password Protection store `{ name, value }` pairs; the value was dropped, so `Lockout Threshold` rendered empty while the policy set it to 10.
- **`-FetchGraphData` reuses an app-only Graph session.** A session opened with `Connect-MgGraph -AccessToken`, a certificate or a managed identity has no `Account`, so it was ignored and the cmdlet opened a browser sign-in, which hangs a CI job. It is now reused when its tenant and roles match. A non-interactive session for another tenant or without a needed role falls back to raw IDs with a warning and never opens a browser. Interactive sessions behave as before.

## [1.0.0] - 2026-11-09

inforcer now has a versioned API (v1) with API clients that log in with a client ID and secret. API keys keep working, but they only reach inforcer's legacy beta API, which inforcer says is due to be retired (no date announced). 1.0.0 supports both. The login decides which API is used, and every cmdlet works with either.

### Features

- **`Connect-Inforcer -ClientId <id> -ClientSecret <secret> -Region uk`** logs in with an inforcer API client and uses the v1 API. The access token is requested at connect and renewed automatically before it expires, or once after a `401`. The secret may be a `SecureString` or a string. `-PassThru`, verbose output and error records never contain the secret, key or token.
- **Every cmdlet works with both logins and returns the module's usual property names.** v1 responses are mapped to the existing names, so most scripts run unchanged. v1-only fields are added, and fields v1 does not have are absent (most visibly `ClientTenantId`; use `MsTenantId`).
- **`-TenantId` takes a Microsoft tenant ID (GUID) or a tenant name with both logins.** Numeric tenant IDs only work with an API key; with client credentials they fail with an error that says what to pass instead.
- **`Invoke-InforcerAssessment` shows inforcer's own compliance score with client credentials**, the number the portal shows. With an API key it is still `Pass ÷ (Pass + Fail)`.
- **v1 rate limits are handled:** a `429` is retried up to 3 times, honouring `Retry-After` (at most 300 s per wait). Report-file downloads are not retried on `429`. API-key behaviour is unchanged (a `429` fails at once).
- **Skipped policy types are named.** With client credentials, `Get-InforcerTenantPolicies`, Export and Compare warn when inforcer could not read a policy type, naming the type and the reason (the API's `failedPolicyTypes`).
- **`Compare-InforcerEnvironments` can compare across logins:** pass one session from each login with `-SourceSession` / `-DestinationSession`.
- **Piped tenants are labelled.** Piping tenants into `Get-InforcerBaseline`, `Get-InforcerAlignmentDetails`, `Get-InforcerTenantPolicies`, `Get-InforcerUser`, `Get-InforcerGroup`, `Get-InforcerRole` or `Get-InforcerSecureScore` adds `TenantId` to each result, and `-OutputType JsonObject` returns one JSON array for all of them. Piping one tenant into `Invoke-InforcerAssessment` adds `TenantId` to its checks. Calls without pipeline input are unchanged.
- **`Compare-InforcerEnvironments` collects both tenants at the same time**, so a comparison takes about as long as its slower side.
- **Credentials never follow a redirect.** API calls, the token request, report downloads, assessment runs and the `Connect-Inforcer` check stop at an HTTP 3xx with a message naming the target.

### Changes for API-key users

API-key output is identical to 0.8.0 (checked live, side by side), except for these fixes and decisions:

- `Connect-Inforcer -ApiKey` prints a warning that API keys use the legacy beta API and how to switch to an API client.
- `Connect-Inforcer -BaseUrl` must be `https://`. A host without `/api` now gets it appended.
- `Connect-Inforcer -PassThru` returns only the session hashtable. It used to return the session plus a status object, so the documented `$s = Connect-Inforcer -PassThru` failed when passed to `-SourceSession`.
- **Piping several tenants now handles every tenant** in `Get-InforcerTenantPolicies`, `Get-InforcerBaseline`, `Get-InforcerAlignmentDetails` and `Export-InforcerTenantDocumentation`; before, only the last piped tenant was processed. `Invoke-InforcerAssessment` collects piped tenants into one multi-tenant run, the same as passing them to `-TenantId`.
- `Export-InforcerTenantDocumentation -FetchGraphData` shows the Microsoft Learn names for 11 Conditional Access apps. For example, `01cb2876-…` is Device Registration Service (it said Global Secure Access) and `de8bc8b5-…` is Graph Explorer (it said Microsoft Graph Command Line Tools).
- `Get-InforcerSupportedEventType` returns the live list of event types. A parsing bug made it always fall back to its built-in list of 80, and a list of exactly one type now comes back as one type.
- `Get-InforcerUser -OutputType JsonObject` returns JSON instead of failing with "cannot call a method on a null-valued expression".
- `Get-InforcerReportRun -IncludeOutputs` / `-Wait`: each embedded output carries `runId`, so the documented `… | ForEach-Object { $_.outputs } | Save-InforcerReportOutput` bulk download works.
- Error messages: HTTP 400 errors show the API's title, detail and field errors. Network failures carry the `Inforcer API request failed:` prefix. Export and Compare report a failed policy fetch as a short message instead of a stack trace. `-ErrorVariable` holds the module's `ApiRequestFailed_<status>` record.
- Security: `$Error` and `Get-Error` no longer contain the API key after a failed call (0.8.0 kept it in the request headers), and `Test-InforcerConnection -Verbose` no longer prints part of the key. `-Debug` on report downloads and run polling (`Save-InforcerReportOutput`, `Invoke-InforcerReport`, `Get-InforcerReportRun -Wait`) no longer prints the key in the request headers, and an error about a non-JSON answer no longer quotes it.
- Export and Compare no longer label a report with another tenant's name when a tenant record is missing.
- `Export-InforcerTenantDocumentation` HTML: the header counts only the baselines the tenant is the source or a member of (it counted every baseline the credential can see), shows no count when `-Baseline` filters the report, and reads "1 product", "1 policy", "1 baseline".
- **Failed requests are no longer hidden.** `Get-InforcerUser -UserId` reports a failed request (it returned nothing, even with `-ErrorAction Stop`). `Get-InforcerAlignmentDetails -BaselineId` reports it as an error instead of a warning. An empty answer from the API gives "API returned an empty response" instead of "You cannot call a method on a null-valued expression". `Get-InforcerUser`, `Get-InforcerGroup` and `Get-InforcerAuditEvent -OutputType JsonObject` return nothing when a page fails, instead of an incomplete list.
- `Invoke-InforcerReport`: TAB completion of assessment IDs works before `-ReportType` is bound.
- **Report downloads** (`Invoke-InforcerReport`, `Save-InforcerReportOutput`) never overwrite an existing file: a taken name is saved as `name (1).ext`, `name (2).ext`, and so on. A server file name that starts with a dot gets a leading underscore (`.csv` becomes `_.csv`), and `-FileName` writes your name directly. On Windows the files are marked as downloaded from the internet, so Office opens them in Protected View. `Invoke-InforcerReport -Open` no longer launches `.xls` files; it opens the folder.
- **Redirects:** when the API answers with a redirect, the call (including `Connect-Inforcer` and assessment runs) fails with a clear message instead of following it.
- **Exported files neutralise formulas:** Excel documentation writes values that start with `=` as text (`'=…`) and no longer turns web addresses into links; `Invoke-InforcerAssessment` CSV files prefix values that start with `=`, `+`, `-`, `@`, a tab or a carriage return with `'`. Markdown documentation encodes `&`, `<` and `>` in every name, including baseline, product and category headings (same text once rendered), and HTML reports show names with quotes or markup as plain text.
- **The settings catalog updates again** when a newer catalog is released (it never refreshed after the first download), and a broken or oversized download no longer replaces the cached catalog.
- **Piping tenants into `Get-InforcerBaseline` or `Get-InforcerAlignmentDetails`** reads baselines and scores once per call, so results no longer repeat.
- The multi-tenant assessment matrix (`Invoke-InforcerAssessment -OutputPath`) keeps each tenant's own result when two tenants have the same name; it used to show one tenant's result for both.
- `Get-InforcerAlignmentDetails` shows `AlignmentScore` as the number inforcer reports (for example `92.79`). It used to be text rounded to one decimal with a comma (`"92,8"`), or a whole number, so sorting and filtering on it now work.
- `Get-InforcerAlignmentDetails -Tag` with a tag no tenant has returns no rows and a warning; it used to return every row. The same goes for piped tenants that do not exist.
- `Get-InforcerAuditEvent` without `-EventType` makes one search instead of one per 10 event types. Events come back in the API's order instead of grouped by type, `-MaxResults` returns the first events of that order, and the call no longer refreshes the `-EventType` completion list. Events whose type the old per-type search missed, such as `apiKeyCreate` and `apiClientCreate`, are now returned.
- `Export-InforcerTenantDocumentation`:
  - The "Profile type" column is filled again (from the policy type id; the legacy API stopped sending the name).
  - Entra, SharePoint and Microsoft 365 settings policies show the name inforcer gives them. "Require Multifactor Authentication to register or join devices" moves to Device settings and "Enable guest self-service sign up via user flows" to External Identities.
  - Piping several tenants with `-OutputPath` set to a file stops at the second tenant with an `OutputPathIsFileForSeveralTenants` error instead of overwriting the file. `-Show` opens each HTML file once.
- **`-FetchGraphData`** (Connect, Export, Compare) asks for `Directory.Read.All`, `Policy.Read.All` and `DeviceManagementConfiguration.Read.All`, so a consent prompt can appear once. Names come from the tenant for custom directory roles and every Conditional Access application, one tenant's names never show up in another tenant's document, and a call Graph refuses warns at once (naming the missing scope) instead of retrying for about 6 seconds.
- An assessment run's HTTP errors show the response body as compact JSON.

### Migration from API key to client credentials

1. Create an API client in the inforcer portal (Configure > REST API) and grant the permissions for the cmdlets you use. The secret is shown once; keep it in a vault or as a `SecureString`.
2. Replace `Connect-Inforcer -ApiKey $key` with `Connect-Inforcer -ClientId $id -ClientSecret $secret`.
3. Replace numeric tenant IDs with the Microsoft tenant ID or tenant name, and read `MsTenantId` instead of `ClientTenantId`.

The full per-object difference list is in [docs/API-REFERENCE.md](docs/API-REFERENCE.md#v1-api-client-credentials); the login table is in the README.

### Documentation

- README, CMDLET-REFERENCE and API-REFERENCE cover both logins, the migration steps, the v1 permissions per cmdlet and a short note on personal data in output files.
- New: the Graph scopes and endpoints `-FetchGraphData` uses, the download rules for report files, redirect handling, the alignment-details field mapping, and per-endpoint sections for assessments and alignment details. Endpoint lists, example output and help examples were checked against the code (examples use tenant names or GUIDs, so they work with both logins).

### Tests

- 378 new Pester tests cover the v1 transport, token renewal, field mapping, every cmdlet on v1, error scrubbing, pipeline input, download safety, redirect refusal, settings-catalog refresh and Graph enrichment (856 in total).

## [0.8.0] - 2026-10-22

### Features

- **Multi-tenant `Invoke-InforcerAssessment -OutputType JsonObject` reports `NotAssessed` per tenant** next to `Passed` and `Failed`, so `TotalChecks` = `Passed` + `Failed` + `NotAssessed`.

### Bug Fixes

- **`Invoke-InforcerAssessment` no longer counts checks it could not assess as failures.** The API now returns `findings.status` per check: `pass`, `fail`, `insufficientPermissions` or `error`. The last two mean the check never ran, but they also carry `compliant: false`. The cmdlet only read `compliant`, so these checks came out as `Fail`, the HTML report marked them Non-Compliant, and the score went down. A live CIS Microsoft 365 L1 + L2 run returned two Privileged Identity Management checks as `error`, which turned 79 of 106 (74.5%) into 79 of 108 (73.1%).
  - `Status` is now `Pass`, `Fail`, `InsufficientPermissions` or `Error`. When the API sends no `status`, `compliant` decides as before.
  - The compliance score counts assessed checks only: `Pass ÷ (Pass + Fail)`. `Failed` no longer includes unassessed checks.
  - Both HTML reports show unassessed checks in grey as **Not Assessed** (a `?` in the matrix), with their own count and filter. The matrix's "All Passed" filter no longer includes rows where a tenant was not assessed. CSV exports carry the new `Status` values.
  - **Migration:** a script that treats everything other than `Pass` as a failure should compare with `-eq 'Fail'` instead.

## [0.7.3] - 2026-09-14

### Bug Fixes

- **`Test-InforcerConnection` now returns `$true` / `$false`.** It previously wrote to the host and returned nothing at all, so `if (Test-InforcerConnection) { ... }` was always false — the `Test-*` verb promised a predicate the cmdlet never delivered. It now returns a boolean; the host output is unchanged.
  - **Failures are warnings, not errors.** "Not connected" and a failed API call used to call `Write-Error`. That cannot coexist with a predicate: `Test-InforcerConnection -ErrorAction Stop` would throw instead of returning `$false`, as would any call once `$ErrorActionPreference` is `Stop` at global scope. (A script-scope `$ErrorActionPreference` does *not* reach a module cmdlet, so that case was never affected.) Both paths now use `Write-Warning`.
  - **Migration.** Anything reading `-ErrorVariable` from this cmdlet should read `-WarningVariable` instead. The sharper edge: a script running under `Stop` that called `Test-InforcerConnection` bare, relying on the throw to abort, now continues past it — check the return value instead, e.g. `if (-not (Test-InforcerConnection)) { throw 'no connection' }`. Nothing inside the module calls this cmdlet and neither does the MCP server, so the blast radius is your own scripts.

## [0.7.2] - 2026-09-11

### Bug Fixes

- **`Get-Help` now shows the JSON path for every cmdlet that has one.** `Get-InforcerReportRun`, `Get-InforcerReportType`, `Get-InforcerUser`, `Invoke-InforcerAssessment`, `Invoke-InforcerReport` and `Save-InforcerReportOutput` all documented `-OutputType` but never demonstrated it, so `Get-Help <cmdlet> -Examples` gave no hint that JSON output existed. `docs/CMDLET-REFERENCE.md` had covered all six for a while; only the in-shell help was missing them. A test now covers all 15 `-OutputType` cmdlets so the two can't drift apart again.
- **API validation errors no longer lose the reason that explains them.** When an entry in the API's `errors[]` array doesn't match any known shape, the module falls back to dumping it as JSON so you still see something actionable — but it dumped at `-Depth 5`. That fallback runs *precisely* when the entry's shape is unknown, so there was no basis for assuming the useful field sat above the cut. Past the limit PowerShell substitutes `@{...}`, which isn't JSON, emits a truncation warning into your stream, and drops the rest: a nested `{"reason":"tenant not in key scope"}` came out as `{"L8":{"L7":{"L6":{"L5":{"L4":{"L3":"@{L2=}"}}}}}}`. Now `-Depth 100`, matching every other `ConvertTo-Json` in the module.

## [0.7.1] - 2026-09-11

### Bug Fixes

- **macOS and iOS configuration profiles now show what is actually in the profile.** The `payload` field of a custom configuration profile is a base64-encoded `.mobileconfig` — a plist XML document — and the reports printed the base64 verbatim. A 2,300-character wall of `PD94bWwgdmVyc2lvbj0iMS4w…` told you a profile existed and nothing about what it configured, so `macOS - Security - D - Google Chrome - Extensions` never revealed which extensions it allowed. `Export-InforcerTenantDocumentation` and `Compare-InforcerEnvironments` now decode it and render the plist in a collapsible, syntax-highlighted block alongside the existing script and JSON blocks.
- **Script hashes are no longer decoded into mojibake.** `hashedScriptContent` is a raw digest, and the base64 decoder matched it on name alongside `scriptContent`, so macOS and Windows script policies rendered a "Hashed Script Content" block full of replacement characters (`V<FFFD><FFFD>0<FFFD><FFFD>…`) presented as viewable script. The decoder now verifies the decoded bytes really are text and leaves anything else as base64, which also covers signed `.mobileconfig` profiles and any future binary field — the property name alone was never a safe test.
- **Code blocks scroll horizontally instead of wrapping.** `white-space: pre-wrap` plus `word-break: break-all` re-flowed every code block to the column width and broke lines mid-identifier, which flattened the nesting of a plist and split shell variables in half. Both renderers already declared `overflow-x: auto` — the intent was always horizontal scrolling, it just never took effect. Indentation is now preserved and long lines scroll, for plists, scripts and compliance rules JSON alike.
- **Multi-line values no longer break the Markdown export.** Decoded scripts and plists contain newlines, and a newline ends the row in a GFM table, so any policy with script content silently destroyed the rest of its settings table. Newlines are now escaped to `<br>`. The Markdown and Excel exports also leaked the internal `__SCRIPT_CODE__` render marker into the value column; both strip it.

## [0.7.0] - 2026-09-09

### Breaking Changes

- **`Compare-InforcerEnvironments` and `Export-InforcerTenantDocumentation` no longer write files by default.** Both had `$OutputPath = '.'` plus an unconditional `Start-Process` on the rendered HTML, so neither could run without dropping a file into the caller's working directory and spawning a browser window. In a CI pipeline or a container that is wrong twice over: the file is litter, and there is nothing to open it with.
  - Writing now happens only when `-OutputPath` is given. There is no default. `-OutputPath`'s presence *is* the opt-in — a separate `-Export` switch would carry no information the path does not already carry.
  - **Opening a browser is unchanged for interactive use.** The new `-Show` switch defaults to on at a prompt and off on a build agent (`CI`, `TF_BUILD`, `GITHUB_ACTIONS`, `GITLAB_CI`, `JENKINS_URL`, `TEAMCITY_VERSION`, `BUILDKITE`), via `Test-InforcerInteractiveHost`. Passing `-Show` or `-Show:$false` always beats the detection. The two halves of this change had different justifications and only one of them survived scrutiny: a default `-OutputPath` writes a file nobody asked for, but opening a report you *did* ask for by passing `-OutputPath` is the continuation of an explicit request, not a surprise. The original driver for suppressing it — the MCP server invoking the cmdlet and spawning a browser — no longer exists: the MCP reads the REST API directly and never shells out to PowerShell (`src/manifest.ts`: "a pointer, not an integration: the repos never call each other").
  - **Without `-OutputPath` the cmdlets return the model instead of `System.IO.FileInfo`** — the comparison hashtable from `Compare-InforcerEnvironments`, the DocModel hashtable from `Export-InforcerTenantDocumentation`. This makes it possible to read alignment scores or tenant configuration without producing artefacts.
  - **Migration:** add `-OutputPath <dir>` to any call that relied on files appearing in the working directory. Scripts consuming the `FileInfo` return value need `-OutputPath` to keep that return type. Nothing is needed for the browser: interactive callers keep the old behaviour, and CI callers that never wanted it now get a file only. Add `-Show:$false` to an interactive script that writes many reports in a loop and does not want a window per tenant.

### Features

- **HTML reports open automatically again in an interactive session — and never on a CI runner.** `Compare-InforcerEnvironments` and `Export-InforcerTenantDocumentation` gained `-Show`, which defaults to `(Test-InforcerInteractiveHost)`: true at a prompt, false when `CI`, `TF_BUILD`, `GITHUB_ACTIONS`, `GITLAB_CI`, `JENKINS_URL`, `TEAMCITY_VERSION` or `BUILDKITE` is set. `-Show` forces it and `-Show:$false` suppresses it; an explicit value always beats the detection, so a script writing one report per tenant in a loop opts out with a single flag. The detection is deliberately conservative — it answers "is this definitely not a build agent", not "is there definitely a browser", because `[Environment]::UserInteractive` is true for most non-Windows PowerShell sessions including scripted ones, leaving the CI variables to carry the weight. See **Breaking Changes** for why only half of the original opt-in change survived.

- **`Get-InforcerGroup -Group` now shows `MembershipRule` and `OnPremisesSyncEnabled` by default.** Both were returned by the by-ID endpoint and dropped by the `Format.ps1xml` view, so the property that says what a dynamic group actually *does*, and the one that says whether a group is even editable in the cloud, were invisible unless you knew to ask for `Select-Object *`. `MembershipRule` is guarded by an `ItemSelectionCondition` and appears only when populated, so static groups render exactly as before instead of gaining a permanently blank line. `OnPremisesSyncEnabled` is always shown and renders the API's three states distinctly — `True`, `False (cloud-only)` for `null`, `False (no longer syncing)` for an explicit `false` — because a bare blank cannot distinguish "never synced" from "de-synced", and the two mean different things when you are deciding where a group can be changed.

  **`MembershipRule` is not obtainable from the group *list*.** `GET /beta/tenants/{id}/groups` emits the `membershipRule` key but leaves it `null` on every group, `DynamicMembership` ones included — verified against a live tenant, where `-Group` on the same group ID returns `(user.userType -eq "Member")` and the list returns `null`. `docs/API-REFERENCE.md` claimed the opposite (added in this release's Documentation section, from the #39 OpenAPI drift snapshot) and has been corrected; `onPremisesSyncEnabled` is absent from the list payload entirely. The `GroupSummary` view carries the same conditional row so it lights up with no code change if the API starts filling it, but today it renders nothing — reading rules across a tenant costs one call per dynamic group. Filed as item 26 in the API feedback document.

### Bug Fixes

- **`Invoke-InforcerAssessment` could never reach the API.** Every call failed with `400 ValidationFailure — "Unspecified content type application/json is not allowed."` `POST /beta/tenants/{id}/assessments/{assessmentId}/runs` accepts no request body and rejects *any* `Content-Type`. Removing the header from the hashtable was not enough: `Invoke-RestMethod` supplies `application/x-www-form-urlencoded` on a bodyless POST, which is rejected the same way. Now sends `-ContentType ''`, which suppresses it entirely.
- **`Invoke-InforcerAssessment -MultiTenant` crashed instead of reporting when every tenant failed.** The run loop fell through to renderers whose `-TenantResults` is mandatory, producing `Cannot bind argument to parameter 'TenantResults' because it is an empty collection` — a parameter-binding error that said nothing about why the runs failed. A single guard after the loop now covers the JSON, HTML and CSV paths and emits `NoAssessmentResults`.
- **`Compare-InforcerEnvironments -SourceBaselineId` reported a meaningless alignment score.** Scoping the source left the destination at its full policy set, so N baseline policies were compared against the destination's entire estate and every destination-only policy counted as a deviation: a 3-policy baseline against a 756-policy tenant scored **0.2%** where Inforcer's own alignment for the same pair is 100%. The docstring advertised exactly that one-sided form as an example. The destination now inherits `-SourceBaselineId` unless `-DestinationBaselineId` overrides it (same pair now scores 100% over 3 items). When the destination genuinely is not a member of the baseline it falls back to its full policy set with a warning naming the consequence, rather than erroring; an explicitly passed `-DestinationBaselineId` that fails is still an error.
- **`Compare-InforcerEnvironments -ExcludeOS` was a no-op for every value its own documentation gave as an example.** It matched only the product name (`Entra`, `Intune`, `Defender`, …), while the OS lives in the category key built from `primaryGroup` (`Windows`, `macOS`, `iOS/iPadOS`, `Android`). `-ExcludeOS 'macOS','iOS'` removed 0 of 2229 items while reporting success. It now matches the category key as well as the product name, so `-ExcludeOS 'macOS','iOS'` removes 720 items and passing a product name still works.
- **`-FetchGraphData` silently installed a module onto the machine.** `Connect-InforcerGraph` ran `Install-Module Microsoft.Graph.Authentication -Scope CurrentUser -Force -AllowClobber` with no consent when the module was absent. `-Force` suppresses the untrusted-repository prompt and `-AllowClobber` permits overwriting commands owned by other modules — neither is appropriate for a read-only reporting module, and on a locked-down or offline host it failed with a PowerShellGet error rather than saying what was missing. It now detects and reports, naming the install command, matching how the `ImportExcel` dependency is already handled. A **warning**, not an error: every caller already falls back to raw ObjectIDs on a null Graph context, and `Write-Error` would have terminated that graceful path under `$ErrorActionPreference = 'Stop'`.

- **`Connect-Inforcer` reported `Connected` for an expired API key.** The validation probe interprets a 4xx carrying the Inforcer app envelope (`success`/`errorCode`/`errors`) as "subscription is live, this key just lacks the scope for `/beta/baselines`" — deliberately, so a key holding only `Reports.Read` can still connect. An expired key returns that *same* envelope, down to `errorCode: "forbidden"` — `403` + `{"data":null,"errorCode":"forbidden","success":false,"message":"A valid API key is required to access this endpoint.","errors":["API key has expired."]}` — so it passed validation and every subsequent cmdlet failed with a 403 the session had just promised would not happen. Neither the status code, the envelope shape nor `errorCode` separates the two cases, and the API exposes no key-introspection endpoint (no `/beta/me`, no scope list) — so `errors[]` is the only signal available. The probe now reads it and refuses to connect when it names a key-lifecycle problem (expired, revoked, deactivated, disabled). It reads `errors[]` *only*, never the top-level `message`: the API serves that same generic `a valid API key is required…` sentence for plain scope denials, and matching it would lock out every narrow-scope key — the one thing this validation must never do, since a key holding only `Reports.Read` is a legitimate caller.

  Connecting on a denied probe is still correct, but it now says so instead of hiding it under `-Verbose`: a key whose probe returned 403 gets a warning that the subscription is live and the key is not expired, but its scopes are unverified, so a later 403 is a scope gap rather than a bad session. Filed with the API team as item 25 in the feedback document, with the fix that would remove the string matching: a distinct `errorCode` for key-level failures, or `401` for an invalid credential versus `403` for an unpermitted one, or a `GET /beta/me` returning `{isActive, expiresAt, scopes[]}`.

- **`Export-InforcerTenantDocumentation -Tag` rendered an empty document when nothing matched.** A 0.1 KB file and exit 0 reads as "nothing in this tenant is tagged that way" when the likelier cause is a tag name that does not exist. It now emits `TagMatchedNothing` and names the tags that do exist, writing no file.

- **`Export-InforcerTenantDocumentation -Format Markdown` named the wrong baseline in the header.** The Markdown header printed `DocModel.BaselineName`, which `ConvertTo-InforcerDocModel` fills with the *first baseline attached to the tenant* — unrelated to `-Baseline`. Exporting the Blueprint Library filtered to `Tier 2 - Enhanced` produced a correctly filtered 238-policy document headed `*Baseline: … Tier 0 - Initiate*`, and an unfiltered export named a baseline it was not scoped to at all. The header now reads `FilterBaseline`, the same field the HTML renderer already used, so it names the baseline actually filtered on and is omitted when there is none. `-Tag` is now shown in the Markdown header too, matching HTML.

### Documentation

- `-OutputPath`, the new `-Show` switch, and the changed return types documented in `Get-Help` and `docs/CMDLET-REFERENCE.md` for both affected cmdlets. The **Output** sections of both entries in `docs/CMDLET-REFERENCE.md` still promised a `FileInfo` return and an auto-opening browser — the parameter tables had been corrected but the return-type prose had not.
- `-ExcludeOS` help now states that matching applies to both product names and platform category keys, in `docs/CMDLET-REFERENCE.md` as well as `Get-Help`.
- `membershipRule` added to the **TenantGroupSummary** schema in `docs/API-REFERENCE.md`, picked up from the OpenAPI drift snapshot in #39, which the nightly workflow updates without touching the hand-written reference. The entry originally read "the API now returns it on the group *list* endpoint as well as by-ID" — the schema says so, the runtime does not: the key is emitted and always `null`. Corrected to say exactly that, with the by-ID endpoint named as the only source. A schema gaining a property is not evidence the property is populated; this one was documented off the snapshot without a live check.
- `onPremisesSyncEnabled` in the **TenantGroup** schema now documents all three states (`true` / `false` / `null`) rather than "whether synced from on-premises AD", which read as a plain boolean and gave `null` no meaning.
- `-SourceBaselineId` help documents destination inheritance and the non-member fallback; the stale example claiming a one-sided comparison against "all Fabrikam policies" corrected.
- Versioning note above clarified: pre-1.0, breaking changes bump MINOR under a **Breaking Changes** heading rather than MAJOR.
- `-Show`'s interactive/CI default documented in `Get-Help` and the `docs/CMDLET-REFERENCE.md` parameter tables for both cmdlets, and the **Output** sections of both entries corrected — they still said the report "opens in the default browser only when `-Show` is passed", which stopped being true when the default changed.
- `Get-InforcerGroup` example output in `docs/CMDLET-REFERENCE.md` now shows a real dynamic group with its `MembershipRule` and the `OnPremisesSyncEnabled` three-state table, plus the per-group call needed to read rules in bulk.

## [0.6.0] - 2026-07-06

### Features

- **New cmdlet: `Get-InforcerSecureScore`** — retrieves the current and historic Microsoft Secure Score for a tenant from `GET /beta/tenants/{tenantId}/secureScores`. Returns the current score, max score, licensed user count, enabled services, up to 90 days of daily score history, per-category scores, and actionable control profiles with remediation guidance. `-TenantId` accepts numeric ID, GUID, or tenant name (name/GUID resolution via `Resolve-InforcerTenantId`). Supports `-OutputType JsonObject`. Required scopes: `Tenants.SecureScores.Read` + `Tenants.Read` (only when `-TenantId` is a GUID or tenant name). PSTypeName `InforcerCommunity.SecureScore` with a ListControl default view showing:
  - `CurrentScore` / `MaxScore` / `CurrentScorePercentage` (capped at 2 decimals for display) / `LicensedUserCount` / `EnabledServices` (joined).
  - `ScoreHistory` — day count + `first → last` ISO 8601 date range + latest score. Culture-safe: dates use InvariantCulture so nl-NL / de-DE etc. all read the same as en-US.
  - `ControlCategoryScores` — every category inline, e.g. `Identity: 49.13/71, Apps: 177/198, Data: 7/9, Device: 769.75/989`.
  - `ControlProfilesCount` and `TopRecommendations` — the 3 highest-`scoreDifference` open controls, so "what do I fix next" is on-screen without drilling.
  - `Hint` — points to `.ControlProfiles | Sort-Object ScoreDifference -Descending`, `.Scores`, and `.ControlCategoryScores[0].HistoricScores` for the full data.
- **New nested PSTypeName: `InforcerCommunity.SecureScoreControlProfile`** — every item in `.ControlProfiles` gets this type inserted, so `$s.ControlProfiles | Format-List` renders a compact view (`Title`, `ControlCategory`, `Service`, current/max score with potential gain, `RemediationImpact`, `ActionUrl`, `Id`) instead of dumping the giant HTML `remediation` blob. The full remediation HTML is still on the object as `.remediation` when needed.
- **`Get-InforcerAuditEvent -User <string>`** — new parameter that server-side filters audit events by the specified user (matches the `user` field in the `POST /beta/auditEvents/search` request body). Previously users had to fetch all events and filter client-side.
- **`Id` alias on audit event output** — `AuditEvent` objects now expose the raw `id` field as PascalCase `Id`, consistent with every other object type in the module.
- **Dynamic `-EventType` tab completion** — the completer on `Get-InforcerAuditEvent -EventType` now reads `$global:InforcerCachedEventTypes`, which `Get-InforcerSupportedEventType` refreshes with the live server-side list on any authenticated call. New event types the API adds appear in tab completion automatically after the next `Get-InforcerSupportedEventType` call — no module release required. A static fallback list (currently 80 event types) covers the pre-connect case.
- **`Get-InforcerSecureScore` nested aliasing extended** — `.ControlCategoryScores` and its inner `.historicScores` now get PascalCase aliases too (previously only top-level, `.Scores`, and `.ControlProfiles` were aliased).

### Documentation

- **`Required API scope(s):` line added to `Get-Help` output for 13 cmdlets** — `Compare-InforcerEnvironments`, `Export-InforcerTenantDocumentation`, `Get-InforcerAlignmentDetails`, `Get-InforcerAssessment`, `Get-InforcerAuditEvent`, `Get-InforcerBaseline`, `Get-InforcerGroup`, `Get-InforcerRole`, `Get-InforcerSupportedEventType`, `Get-InforcerTenant`, `Get-InforcerTenantPolicies`, `Get-InforcerUser`, `Invoke-InforcerAssessment`. Users no longer need to leave PowerShell and open `docs/API-REFERENCE.md` to learn which scope a cmdlet needs. Follows the pattern already used by the Reports cmdlets.
- **Removed stale `PolicyDiffFormatted` mention** in `docs/CMDLET-REFERENCE.md` — the property was removed from the module in an earlier version (see FINDINGS #63) but one line in the docs was missed.
- Added `Get-InforcerSecureScore` section to `docs/CMDLET-REFERENCE.md`; endpoint description, schemas (`TenantSecureScoreDetails`, `TenantSecureScoreHistoryPoint`, `TenantSecureScoreControlProfile`), and scope-mapping row added to `docs/API-REFERENCE.md`; cmdlet added to the README public-surface table.
- Expanded the `Get-InforcerSecureScore` docs and `Get-Help` examples with 10 drill-in patterns: sort recommendations by score gap, filter by control `Id`, group open work by category with total potential gain, drill into a category's daily history, `Export-Csv` for a remediation ticket, `Start-Process` on the top `ActionUrl`, etc.

### Bug Fixes

- **`Get-InforcerUser -UserId` was returning the wrong shape.** Live-API verification exposed this: without `-PreserveStructure`, `Invoke-InforcerApiRequest`'s "unwrap first array property of `.data`" convenience was unwrapping the user object's nested arrays (e.g. `groups`, `assignedLicenses`), so the cmdlet returned an array of group memberships instead of the user detail. `PSTypeName` was never applied. Fix: added `-PreserveStructure` to the API call.
- **New `Get-InforcerSecureScore` needed the same fix on first flight** — same root cause, same defense (`-PreserveStructure` added). Live-verified: cmdlet now returns a single `InforcerCommunity.SecureScore` object with 90-day history, control profiles, and category scores populated as documented.

## [0.5.0] - 2026-06-30

### Features

- **New cmdlet: `Get-InforcerReportType`** — lists all available report types (Active User Count, Tenant Audit Report, Copilot Adoption, etc.) from `GET /beta/reports/types`. Filters by `-Key`, `-Tag`, and `-OutputFormat`. Results cached client-side and reused by tab completion; `-Force` refetches.
- **New cmdlet: `Invoke-InforcerReport`** — queues one or more report runs via `POST /beta/reports/runs`, polls until each run is complete, and saves the outputs to disk. Key capabilities:
  - **Three execution modes** — default is sync + save to the current directory (or `-OutputPath`); `-NoWait` queues and returns immediately with the run IDs; `-NoSave` polls until terminal without writing files.
  - **Auto-open with `-Open`** (aliases `-Show`, `-ShowResult`) — launches each saved file with the OS default handler (HTML → browser, PDF → viewer, CSV/XLSX → spreadsheet). Extensions are allowlisted so the server can't dictate launching an executable.
  - **Pipeline-bindable** — `Get-InforcerReportType -Tag Security | Invoke-InforcerReport -OutputFormat csv -TenantId 482` batches every piped report type into one POST.
  - **Three-phase progress bar** — queue → poll (with elapsed time and poll count) → download → complete.
  - **Friendly input** — `-TenantId` accepts numeric IDs, GUIDs, or tenant names. Unknown report types trigger one auto-refresh of the catalog before failing, so new types ship without forcing a disconnect/reconnect.
  - **Required scopes** — `Reports.Read` + `Reports.Run` (+ `Tenants.Read` only when `-TenantId` is a GUID or tenant name).
- **New cmdlet: `Get-InforcerReportRun`** — lists report runs from `GET /beta/reports/runs` (server caps the result at 500 items / last 7 days). `-Wait` with `-RunId` polls until the run is complete and bypasses a ~4-minute lag between completion and list visibility. `-IncludeOutputs` embeds each run's outputs.
- **New cmdlet: `Save-InforcerReportOutput`** — downloads a specific report output to disk via `GET /beta/reports/runs/{runId}/outputs/{outputId}`. Pipeline-friendly with `Invoke-InforcerReport -NoSave` and `Get-InforcerReportRun -IncludeOutputs`. Uses the server's `Content-Disposition` filename (with full Unicode support); `-FileName` overrides. Sanitizes Windows reserved names (`CON`, `PRN`, `AUX`, etc.) and caps length at 200 characters while preserving the extension. Accepts optional `-ReportType`, `-OutputFormat`, and `-TenantId` (alias `-ClientTenantId`) pipeline-bindable pass-through parameters so the emitted result matches the `InforcerCommunity.ReportRunResult` format view when piped from upstream cmdlets.
- **Dynamic tab completion for `-AssessmentId` on `Invoke-InforcerReport`** — three permission-aware states: not connected (hint to run `Connect-Inforcer`), connected without scope (hint about `Assessments.Read`, denial cached so subsequent TABs are instant), connected with scope (friendly names in the dropdown, opaque assessment ID inserted on selection, `name — id` shown as the tooltip).
- **`Connect-Inforcer` primes the Reports catalog cache** on a successful connect (best-effort, 4-second budget, silent on missing scope) so tab completion on `Invoke-InforcerReport -ReportType` shows live keys on the very first attempt.
- **API errors now include field-level details.** When the server returns a structured `errors[]` array, each entry is rendered into the error text — `Invoke-InforcerReport` against a tenant outside the key's scope now reads *"Validation failed — tenants.includeTenants contains tenant X that is not in the API key's scope"* instead of the generic *"see errors for details"* placeholder. The `x-correlation-id` response header is also captured (visible in verbose output and included in error records) for support tickets.

### Documentation

- Sections for all four Reports cmdlets added to `docs/CMDLET-REFERENCE.md`; Reports endpoints and schemas added to `docs/API-REFERENCE.md`; the new cmdlets (plus `Get-InforcerSupportedEventType`, which was missing) added to the README public surface table.

### Bug Fixes

- **`Connect-Inforcer` now reports a meaningful error on HTTP 401 in PowerShell 7.** Previously the error handler only fired on the PowerShell 5.1 exception type, so PS7 users saw an empty error message when the API key was rejected. Now extracts the status code and message from either exception path.
- **`Connect-Inforcer` accepts any valid API key, regardless of scope.** Customers with keys scoped only to `Reports.Read`, `Assessments.Read`, or `Audit.Read` previously couldn't connect because the validation probe required `Baselines.Read` / `Tenants.Read` and a 403 was treated as failure. The cmdlet now distinguishes "key rejected" from "key valid but scope missing" and accepts the latter.
- **`-AssessmentId` dynamic completer caches denial on HTTP 401 as well as 403.** The gateway returns 401 for both subscription-level rejection and missing scopes; previously only 403 was cached, so the second TAB still hit the network. Both are now cached.
- **JSON depth 100 enforced** in three pre-existing helpers (`Get-InforcerComparisonData`, `Compare-InforcerDocModels`, `Resolve-InforcerGraphEnrichment`) and two cache-metadata writes in `Get-InforcerSettingsCatalogPath` that had no explicit depth — prevents truncation on deep policy structures.
- **`Invoke-InforcerReport -AssessmentId ''` now throws a clear local error** instead of forwarding `assessment-id=''` to the server (which produced a generic validation failure). Empty / whitespace-only values are rejected up front with a hint to run `Get-InforcerAssessment`.

### Tests

- 6 new Pester tests for the `errors[]` array renderer covering field/code/message rendering, plain-string entries, alternate property aliases, null/empty inputs, and unrecognized object shapes. Total suite: 394 pass / 0 fail / 2 legit skips.
- Pre-merge live smoke harness (`Tests/Manual/Live-ApiSmoke.ps1`, gitignored) verified all four Reports cmdlets end-to-end against the DEV API: 24/24 PASS.

## [0.4.0] - 2026-05-15

### Features

- **New cmdlet: `Get-InforcerAssessment`** — lists all available assessments (Copilot Readiness, CIS Benchmarks, Essential Eight, etc.) from `GET /beta/assessments`. Returns assessment name, ID, description, tags, type, and dates.
- **New cmdlet: `Invoke-InforcerAssessment`** — runs an assessment against one or more tenants via `POST /beta/tenants/{id}/assessments/{id}/runs`. Key capabilities:
  - **Friendly name resolution** — `-AssessmentId "Copilot Readiness"` resolves to the assessment ID automatically. `-TenantId` supports numeric IDs, GUIDs, and tenant names.
  - **Async execution with progress** — runs in a background runspace with 10-second progress updates and human-readable elapsed time (e.g., "3m 16s").
  - **Per-check pipeline output** — each check emits as a pipeline object with Status, Scores, Violations, Warnings, Passes arrays for automation.
  - **Multi-tenant mode** — `-MultiTenant` runs against all tenants; `-TenantId "Contoso","Fabrikam"` runs against a subset. Shows per-tenant compliance summary and total elapsed time.
  - **HTML export** — `-OutputPath report.html` generates an interactive single-tenant report with collapsible checks, per-object expandable cards, markdown-rendered descriptions/remediation, and CIS benchmark-style design.
  - **Multi-tenant HTML matrix** — `-MultiTenant -OutputPath matrix.html` generates a full-viewport matrix report with sticky check column, horizontal scroll for 100+ tenants, tenant filter dropdown, search, status filters, slide-out detail panel, and category grouping.
  - **CSV export** — `-OutputPath report.csv` exports flat data with UTF-8 no-BOM encoding. Multi-tenant CSV includes a Tenant column.
  - **JSON output** — `-OutputType JsonObject` returns structured JSON for automation pipelines, both single and multi-tenant.
- **New private helpers** — `Resolve-InforcerAssessmentId` (name/ID resolution), `Invoke-InforcerAssessmentRun` (async single-tenant runner), `ConvertTo-InforcerAssessmentHtml` (single-tenant report), `ConvertTo-InforcerAssessmentMatrixHtml` (multi-tenant matrix).

### Bug Fixes

- **Cross-category DefinitionId reconciliation** — when one tenant uses Endpoint Security templates and another uses Settings Catalog for the same settings, they now reconcile correctly as Matched or Conflicting instead of SourceOnly/DestOnly.
- **Excluded Deployed App Count from comparison** — tenant-specific metadata in App Protection Policies no longer causes false conflicts.
- **Whitespace heuristic replaced with HasDefinitionId flag** — prevents false cross-category reconciliation of single-word setting paths.
- **Dead code removed** — unused `$extraSrc`/`$extraDst` lists, vestigial `DeprecatedSettings` output property.
- **O(n^2) optimization** — setting key union building uses HashSet for O(1) lookups.
- **Where-Object replaced with foreach** — setting count loops follow module conventions.

### Tests

- Added 6 new consistency tests for assessment cmdlets (no-session, parameter binding, JSON output).
- Updated expected cmdlet count from 14 to 16.
- Added cross-category reconciliation tests and Deployed App Count noise exclusion test.

## [0.3.2] - 2026-05-14

### Bug Fixes

- **Cross-category DefinitionId reconciliation** — when one tenant uses Endpoint Security templates (Disk Encryption, Antivirus, Firewall) and another uses Settings Catalog for the same settings, they land in different categories and were never compared. Added a reconciliation pass that matches unmatched settings by DefinitionId across categories, reclassifying them as Matched or Conflicting instead of SourceOnly/DestOnly.
- **Excluded Deployed App Count from comparison** — the "Deployed App Count" setting in App Protection Policies is a tenant-specific metadata value that nobody controls. It was causing false conflicts when comparing identical MAM policies across tenants.

### Tests

- Added cross-category reconciliation tests (4 scenarios: matched, conflicting, no-defId fallback, same-category untouched).
- Added noise exclusion test for Deployed App Count filtering.

## [0.3.1] - 2026-05-01

### Features

- **Baseline-scoped comparison** — `Compare-InforcerEnvironments` now supports `-SourceBaselineId` and `-DestinationBaselineId` parameters. Compare only the policies that belong to a specific baseline instead of the entire tenant. All four modes work: tenant vs tenant, baseline vs tenant, tenant vs baseline, and baseline vs baseline. The report header and filename automatically reflect which baselines are active.
- **Auto-resolve baseline owner tenant** — `-SourceTenantId` and `-DestinationTenantId` are no longer mandatory. When a baseline ID is provided without a tenant ID, the baseline owner tenant is resolved automatically from the API. Example: `Compare-InforcerEnvironments -SourceBaselineId "Tier 1 - Foundations" -DestinationTenantId 14506`.
- **Shared baseline filtering** — extracted the baseline policy filtering logic from `Export-InforcerTenantDocumentation` into a reusable `Select-InforcerBaselinePolicies` private helper. Both Export and Compare now share the same filtering pipeline, reducing code duplication by ~95 lines.

### Bug Fixes

- **Duplicate detection was cross-tenant** — Phase 2 duplicate scan mixed Source and Destination entries into the same bucket, falsely flagging normal cross-tenant value differences (e.g., ASR "Block" vs "Audit") as duplicates. Fixed by scoping detection per-side so only true within-tenant duplicates are detected.
- **Duplicate settings no longer appear in Comparison tab** — settings shown in the Duplicates tab are now fully removed from the Comparison tab (all statuses), using DefinitionId-based matching for reliable identification.
- **Opposite-side context in Duplicates tab** — duplicate entries now show what the other tenant has configured for the same setting, giving full cross-tenant context without leaving the tab.
- **Duplicate detection scoped by platform** — prevents cross-OS false matches (e.g., Windows Edge vs macOS Edge settings).
- **Duplicate detection scoped by DefinitionId** — uses DefinitionId as grouping key instead of display name, preventing false matches on same-named settings from different templates.
- **Duplicate detection scoped by ProfileType and category** — prevents cross-template false matches (e.g., macOS plist "Rules > Comment" for Edge vs Office).
- **Cross-category duplicate detection** — Phase 3 detects the same DefinitionId appearing in different categories (e.g., ASR settings delivered via Endpoint Security AND Settings Catalog profiles).
- **Ambiguous comparisons routed to Manual Review** — when within-side duplicates exist, affected comparisons are sent to Manual Review with structured setting fields instead of showing unreliable results.
- **Manual Review cards not expanding** — `overflow: hidden` on `.mr-split-cell` and `.mr-body` prevented `<details>` elements from opening. Changed to `overflow-x: hidden; overflow-y: visible`.
- **Manual Review layout push-down** — expanding a policy card on one side pushed all cards on the other side down because matched pairs shared a CSS grid row. Replaced with independent column layout so each side flows vertically on its own.
- **API response handling** — improved null/empty response handling and `[char]0` null char splitting in single-quoted strings.

### Improvements

- **Duplicates summary bar** — stats display inline with separators instead of stacking vertically.

## [0.3.0] - 2026-04-16

### Features

- **New cmdlet: `Compare-InforcerEnvironments`** — compares two tenants' Intune configuration and generates an interactive HTML comparison report with 4 tabs: Comparison (flat table with sortable columns, status filters, category dropdown, advanced filters), Manual Review (50/50 source/destination layout with matching policies aligned side-by-side), Duplicates (settings in 2+ policies with different values), and Deprecated (settings flagged by Microsoft). Animated configuration match score with confetti at 100%.
- **New cmdlet: `Get-InforcerGroup`** — retrieves Entra ID groups from an Inforcer tenant. Supports list with search/pagination (GroupSummary) and detail by name or GUID via `-Group` (Group with members). Parameters: `-TenantId`, `-Group`, `-Search`, `-Filter`, `-MaxResults`, `-OutputType`.
- **New cmdlet: `Get-InforcerRole`** — retrieves Entra ID directory role definitions from an Inforcer tenant. Shows display name, description, and whether each role is built-in, enabled, or privileged. Parameters: `-TenantId`, `-OutputType`.
- **`Connect-Inforcer -PassThru`** — returns the session hashtable to the pipeline for cross-account comparison workflows.
- **Script/rules decoding:** Base64-encoded detection scripts, remediation scripts, and compliance rules (`rulesContent`) are automatically decoded and rendered as collapsible code blocks with syntax highlighting (PowerShell blue, Bash red, JSON indigo) in both Export and Compare HTML reports.
- **Friendly setting names:** Non-Settings-Catalog property names are converted from camelCase to Title Case (e.g., `allowBluetooth` → "Allow Bluetooth") across both Export and Compare reports.
- **Graph compliance rules:** When `-FetchGraphData` is specified, compliance policy detection rules (`rulesContent`) are fetched individually from Graph and discovery scripts are linked to parent compliance policies.
- **GitHub issues link:** Both Export and Compare HTML reports include a footer link to report bugs or missing information.

### Bug Fixes

- **Baseline filter matching:** Alignment API uses friendly names (e.g., "Default User Role Permissions") while tenant policies store internal names (e.g., "DefUserRolePerms"). Filter now checks all name fields (`displayName`, `friendlyName`, `name`, `policyData.displayName`, `policyData.name`) and GUID fields independently. Fixes issue where only 31 of 48 baseline policies matched. ([#15](https://github.com/royklo/InforcerCommunity/issues/15))
- **Baseline filter scope:** Excluded `additionalInSubjectUnaccepted` from baseline policy collection — these are tenant-only policies not in the baseline.
- **Intune assignment filters for All Users/All Devices:** Filter properties (`deviceAndAppManagementAssignmentFilterId`/`Type`) are now checked on both the `target` object and the `assignment` level, fixing resolution when API wrappers place filter data at the assignment level. ([#11](https://github.com/royklo/InforcerCommunity/issues/11))
- **Conditional Access GUID resolution:** Group, role, named location, and application GUIDs in CA policy conditions are now resolved to display names via Microsoft Graph when `-FetchGraphData` is used. ([#11](https://github.com/royklo/InforcerCommunity/issues/11))
- **Settings Catalog deferred loading:** Catalog (~65 MB) is only loaded when policyTypeId 10 (Intune/Defender) policies are present. Baselines without Intune policies skip the load entirely.
- **Error messages:** Improved tenant access error messages with specific guidance for 403 (permission) and 404 (not found) failures.
- **Export tenant name in Graph prompt:** Shows tenant friendly name during Graph sign-in (e.g., "Connecting to Microsoft Graph for Contoso...").

### Improvements

- **Friendly CA property names:** 50+ camelCase property names mapped to human-readable labels (e.g., `includeGroups` → "Include Groups", `builtInControls` → "Built-in Controls").
- **Auth combination labels:** camelCase values like `windowsHelloForBusiness` → "Windows Hello for Business", `password,softwareOath` → "Password + Software OATH Token".
- **ISO 8601 duration conversion:** Values like `PT0S` → "0 (immediate)", `P30D` → "30 days", `PT24H` → "24 hours" across all policy types.
- **Well-known app ID resolution:** 22 pre-mapped Microsoft application IDs (Intune, Graph, Teams, etc.) with Graph fallback for unknown IDs.
- **HTML multi-value display:** Comma-separated values render as vertical lists. Lists with 10+ items show first 10 with a "+ N more" expand button.
- **HTML hide empty fields by default:** Empty fields are hidden on page load (toggle still available in sidebar).
- **HTML search filtering:** Search now hides empty product sections and category headers with no matching policies.
- **HTML description visibility:** Long description fields show ~8 lines before requiring expand (previously ~2 lines).
- **Settings Catalog load performance:** Uses `-AsHashtable` for faster JSON parsing with visible progress message and timing.
- **Code quality:** Extracted shared helpers (`$enrichComplianceData`, `$resolveGuid`, `$getSettingPathHtml`), removed ~90 lines of dead code and duplication across 8 files, consolidated GUID resolution patterns, removed unused CSS classes.

### Tests

- Added `Tests/DocModel.Tests.ps1` with 61 tests covering noise exclusion, deprecated detection, duplicate detection (single-tenant, cross-tenant, duplicate-only exclusion), and setting path building.
- Added `Tests/Renderers.Tests.ps1` with 128 tests covering HTML structure, value display, assignments, table enhancements, filtering/navigation, manual review content, duplicate tab, and deprecated badge rendering.
- Added `Tests/GraphResolution.Tests.ps1` with 8 tests covering assignment filter fallback, CA GUID resolution (groups, roles, locations), multi-value handling, and non-GUID value preservation.
- Added consistency tests for `Get-InforcerGroup` and `Get-InforcerRole`: exported cmdlet count, parameter validation, no-silent-failure, parameter binding, and property alias tests for GroupSummary, Group, and Role object types.
- Updated `Tests/SettingsCatalog.Tests.ps1` for friendly setting names, DefinitionId property, and unknown ID handling.

---

## [0.2.0] - 2026-04-02

### Features

- **New cmdlet: `Export-InforcerTenantDocumentation`** — generates comprehensive, human-readable documentation of an entire M365 tenant's configuration. Supports HTML, Markdown, and Excel output formats. Parameters: `-Format`, `-TenantId`, `-OutputPath`, `-SettingsCatalogPath`, `-FetchGraphData`, `-Baseline`, `-Tag`.
- **Settings Catalog runtime fetch:** The module now automatically downloads and caches the Intune Settings Catalog data (~65 MB) from [IntuneSettingsCatalogData](https://github.com/royklo/IntuneSettingsCatalogData) GitHub Releases. Replaces the bundled static `settings.json`. Cache stored at `~/.inforcercommunity/data/` with 24-hour TTL, atomic writes, single retry, and offline fallback.
- **HTML output:** Modern 2025 admin dashboard design with glassmorphism sidebar, collapsible Product > Category > Policy navigation, tag filter pills (AND/OR), real-time search with text highlighting, dark/light mode toggle (localStorage persistence), hide empty fields toggle, show metadata toggle, back-to-top button, notch-style status bar, collapsible long values. Self-contained with embedded CSS and JavaScript (no CDN dependencies).
- **Excel export (`-Format Excel`):** Replaces CSV. Creates an `.xlsx` workbook with one sheet per product, auto-sized columns, filters, and frozen header row. Requires the `ImportExcel` module.
- **Graph integration (`-FetchGraphData`):** Resolves group ObjectIDs to display names, assignment filter IDs to names, and scope tag IDs to names via Microsoft Graph. Validates Graph tenant matches Inforcer tenant.
- **Baseline and tag filtering:** `-Baseline` filters to policies in a specific baseline via alignment details API. `-Tag` filters by Inforcer tag name (case-insensitive).
- **`Connect-Inforcer` updated:** Added `-FetchGraphData` switch to simultaneously connect to Microsoft Graph alongside Inforcer API.
- **`Disconnect-Inforcer` updated:** Now also disconnects Microsoft Graph session when active.

### New Private Functions

- `Get-InforcerSettingsCatalogPath` — 6-tier cache resolution strategy: explicit path → fresh cache → stale remote check → first-time download → fallback → offline with stale cache.
- `Export-InforcerDocExcel` — Renders DocModel to multi-sheet Excel workbook via ImportExcel.
- `Get-InforcerPolicyDisplayInfo` — maps API internal names to Microsoft admin portal categories (Entra 21 settings, SharePoint 11, M365 Admin Center 3).
- `Resolve-InforcerAssignments` — translates assignment `@odata.type` to friendly names (All Devices, All Users, Group Include/Exclude).
- `Connect-InforcerGraph` — auto-installs `Microsoft.Graph.Authentication`, handles Graph sign-in with tenant targeting.
- `Invoke-InforcerGraphRequest` — wraps `Invoke-MgGraphRequest` with retry logic and automatic paging.

### Changes

- `Import-InforcerSettingsCatalog` now delegates path resolution to `Get-InforcerSettingsCatalogPath` instead of looking for bundled/sibling files.
- `Export-InforcerTenantDocumentation` removed inline discovery chain (bundled → sibling → warn). `-SettingsCatalogPath` parameter now documents the auto-download behavior.
- `Export-InforcerTenantDocumentation` `-Format` replaced `Csv` with `Excel`. Removed `ConvertTo-InforcerDocCsv` renderer.
- Removed `module/data/.gitkeep` — settings catalog data is no longer bundled with the module.

### Improvements

- Object arrays (apps, approvedKeyboards) now display item count plus individual items instead of comma-separated empty strings.
- Categories sorted alphabetically and grouped by platform (e.g., Windows > subcategories).
- "All /" prefix stripped from category display names.
- Policy tags shown inline as blue-bordered badges; "None" shown for policies without assignments.
- Progress reporting during export; auto-opens HTML in browser after export.
- Returns `FileInfo` objects for exported files.

## [0.1.0] - 2026-03-30

### Features

- **New cmdlet: `Get-InforcerUser`** — list/search users or get full user detail by ID. Two ParameterSets (List, ById), auto-pagination via continuationToken, server-side `-Search`, `-MaxResults` cap, dual output types (UserSummary, User). Streams results to pipeline immediately.
- **New cmdlet: `Get-InforcerAlignmentDetails`** — replaces `Get-InforcerAlignmentScore`. Supports `-BaselineId` for per-policy alignment detail (matched, deviated, missing). Table and Raw formats. Baseline owner detection auto-includes aligned tenants.
- **New cmdlet: `Get-InforcerSupportedEventType`** — returns supported audit event types (moved from private helper to public cmdlet).
- **Tenant name resolution** — `-TenantId` now accepts tenant name (matched on `tenantFriendlyName` or `tenantDnsName`) in addition to numeric ID and GUID. Works across all cmdlets.
- **Pipeline support** — all cmdlets with `-TenantId` now support `ValueFromPipelineByPropertyName` with `[Alias('ClientTenantId')]` for proper piping (e.g. `Get-InforcerTenant | Get-InforcerUser`).

### Performance

- Switched `Invoke-InforcerApiRequest` from `Invoke-WebRequest` + `ConvertFrom-Json` to `Invoke-RestMethod` for faster API calls across all cmdlets.
- `Get-InforcerTenant` fetches tenant list once and reuses for both name/GUID resolution and output (no duplicate API call).
- `Get-InforcerTenant` JsonObject path filters PSObjects before JSON conversion (no serialize/deserialize round-trip).
- `Resolve-InforcerTenantId` uses `TryParse` instead of regex for numeric and GUID detection.
- All cmdlets use `$null =` instead of `| Out-Null`; removed `ForEach-Object { $_ }` output no-ops.

### Fixes

- `Get-InforcerUser` ById path only emits `UserNotFound` on actual 404 (not on 401/403/500).
- `Get-InforcerUser` JsonObject output no longer includes duplicate PascalCase alias fields.
- `Invoke-InforcerApiRequest` validates response type — non-JSON responses (e.g. HTML from misconfigured BaseUrl) get a clear `NonJsonResponse` error instead of crashing.
- `Invoke-InforcerApiRequest` error responses include HTTP status code in `ErrorId` (e.g. `ApiRequestFailed_404`) for programmatic handling.
- Rate limit detection (HTTP 429 and quota/throttle messages) with friendly error.
- API key redaction uses compiled regex for better performance.

### Documentation

- Added Get-InforcerUser to README, CMDLET-REFERENCE, API-REFERENCE (endpoints + UserSummary/User/UserLicense schemas), and module directory tree.
- Updated all TenantId parameter descriptions to reflect tenant name support.
- Format.ps1xml ListControl views for all object types (Tenant, Baseline, Policy, AlignmentScore, AlignmentDetailPolicy, AuditEvent, UserSummary, User).

### Tests

- 54 consistency tests (was 17): covers all cmdlets, private helpers (Resolve-InforcerTenantId, Add-InforcerPropertyAliases, Filter-InforcerResponse, ConvertTo-InforcerArray), both ParameterSets for Get-InforcerUser, no-silent-failure, JsonObject output.

## [0.0.3] - 2026-03-06

### Features

- PowerShell Gallery–ready metadata.
- README Quick start: example for showing policy changes per tenant.


### Documentation

- README, CONTRIBUTING, and LICENSE wording aligned; CONTRIBUTING.

### Refactoring

- Clearer error messages when API returns forbidden or no data; safer examples in docs.

### Tests

- Help coverage check (Synopsis and Example per cmdlet); parameter binding tests.

## [0.0.2] - 2026-03-06

### Improvements

- Various documentation updates, and test improvements.
- Consistency and no-silent-failure behaviour for all Get-* cmdlets.
- Clearer API error handling and alignment score filtering.

## [0.0.1] - 2026-03-05

### Features

- Initial release of the InforcerCommunity PowerShell module.
- Cmdlets: Connect-Inforcer, Disconnect-Inforcer, Test-InforcerConnection, Get-InforcerTenant, Get-InforcerBaseline, Get-InforcerTenantPolicies, Get-InforcerAlignmentScore, Get-InforcerAuditEvent.
- Tab completion for audit event types (-EventType on Get-InforcerAuditEvent).
- Region support (uk, eu, us, anz) and custom BaseUrl.
- Output types: PowerShellObject and JsonObject (depth 100).

