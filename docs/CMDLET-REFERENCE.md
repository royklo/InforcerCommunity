# Cmdlet Reference

This document describes each cmdlet with parameters, usage examples, and **example output**.

> **Tip**: For detailed property definitions and API schemas, see the [API Reference](./API-REFERENCE.md).

> **Logins**: every cmdlet works with both logins, except `New-InforcerUser`, `Set-InforcerUser`, `Set-InforcerGroup`, `Get-InforcerPolicySnapshot`, `Get-InforcerBaselinePolicies`, `Get-InforcerSharePointSite`, `Get-InforcerTdrThreat`, `Get-InforcerTdrIndicator`, `Get-InforcerTdrLog`, `Get-InforcerTdrAutoContainment` and `Set-InforcerTdrAutoContainment`, which need an API client because the beta API cannot create or change users and groups and has no policy snapshot search, SharePoint or threat detection and response endpoints. An API client (`Connect-Inforcer -ClientId -ClientSecret`) uses the v1 API; an API key (`-ApiKey`) uses the legacy beta API. Each cmdlet lists the beta API-key scopes and the v1 API client permissions it needs. The v1 permission mapping is unconfirmed (see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1)). Tenant IDs: Microsoft tenant ID (GUID) or name on both logins; the numeric Client Tenant ID only with an API key. `-TenantId` has the aliases `ClientTenantId` and `MsTenantId`.

> **Note**: Default output shows key properties. Use `| Select-Object *` to see all properties including raw API fields.

---

## Cmdlet overview

Click a name for its parameters. Under each cmdlet, the endpoints, permissions, examples and example output are folded away: click a line with ▶ to open it.

| Cmdlet | What it does |
|--------|--------------|
| [Connect-Inforcer](#connect-inforcer) | Establishes a secure connection to the inforcer REST API with an API client (`-ClientId`/`-ClientSecret`, v1) or a legacy API key (`-ApiKey`, beta). Supports `-FetchGraphData` to also connect Microsoft Graph. |
| [Disconnect-Inforcer](#disconnect-inforcer) | Disconnects and clears the session (including Graph if connected). |
| [Test-InforcerConnection](#test-inforcerconnection) | Tests the API connection; returns `$true` or `$false`. |
| [Get-InforcerTenant](#get-inforcertenant) | Retrieves tenant information (optional filter by TenantId); `-IncludeSubscriptions` adds the tenant's licences with free seats (API client login only). |
| [Get-InforcerBaseline](#get-inforcerbaseline) | Retrieves baseline groups and members. |
| [Get-InforcerTenantPolicies](#get-inforcertenantpolicies) | Retrieves policies for a specified tenant. |
| [Get-InforcerBaselinePolicies](#get-inforcerbaselinepolicies) | Gets every policy in your own or a shared baseline, and can save them as a backup (API client login only). |
| [Get-InforcerPolicySnapshot](#get-inforcerpolicysnapshot) | Searches policies across tenants by type, category, tag or baseline, with their tags and baselines (API client login only). |
| [Get-InforcerSharePointSite](#get-inforcersharepointsite) | Lists a tenant's SharePoint sites and OneDrives with their sharing exceptions, links and guests (API client login only). |
| [Get-InforcerAlignmentDetails](#get-inforceralignmentdetails) | Retrieves alignment scores (table or raw format). |
| [Get-InforcerAuditEvent](#get-inforcerauditevent) | Retrieves audit events (optional EventType, date range; -EventType has tab completion). |
| [Get-InforcerSupportedEventType](#get-inforcersupportedeventtype) | Returns the canonical list of audit event types accepted by `Get-InforcerAuditEvent -EventType`. Drives the tab completer; cached after first call. |
| [Get-InforcerUser](#get-inforceruser) | Retrieves users from a tenant (list/search or detail by UserId); `-IncludeAuthenticationMethods` adds their sign-in methods and `-IncludeMailbox` their Exchange Online mailbox (API client login only). |
| [New-InforcerUser](#new-inforceruser) | Creates a Microsoft Entra user in a tenant (API client login only). |
| [Set-InforcerUser](#set-inforceruser) | Updates a user's profile, manager or sign-in, changes licences and group memberships, changes their mailbox (shared mailbox, online archive, automatic replies, forwarding, permissions, calendar sharing, mail groups, email addresses, inbox rules, mail apps, address lists), resets their password, removes sign-in methods or resets MFA, issues a Temporary Access Pass, or signs them out everywhere; only the fields you pass change (API client login only). |
| [Get-InforcerGroup](#get-inforcergroup) | Retrieves Entra ID groups from a tenant (list/search or detail by GroupId). |
| [Set-InforcerGroup](#set-inforcergroup) | Adds users to a group and removes others from it, in one request (API client login only). |
| [Get-InforcerRole](#get-inforcerrole) | Retrieves Entra ID directory role definitions from a tenant. |
| [Get-InforcerSecureScore](#get-inforcersecurescore) | Retrieves the current and 90-day historic Microsoft Secure Score for a tenant, including per-category scores and actionable control profiles. |
| [Get-InforcerTdrThreat](#get-inforcertdrthreat) | Retrieves the threats inforcer's threat detection and response raised (search, or one with its summary and indicators) (API client login only). |
| [Get-InforcerTdrIndicator](#get-inforcertdrindicator) | Retrieves threat detection and response indicators (detections), by search or by id (API client login only). |
| [Get-InforcerTdrLog](#get-inforcertdrlog) | Searches the sign-in and audit log events inforcer's threat detection and response collected from a tenant (API client login only). |
| [Get-InforcerTdrAutoContainment](#get-inforcertdrautocontainment) | Retrieves whether auto-containment (inforcer acting on threats by itself) is on for a tenant, and its settings (API client login only). |
| [Set-InforcerTdrAutoContainment](#set-inforcertdrautocontainment) | Turns auto-containment on or off and changes what it may do; asks for confirmation (API client login only). |
| [Export-InforcerTenantDocumentation](#export-inforcertenantdocumentation) | Generates comprehensive tenant documentation in HTML, Markdown, or Excel format. Pass `-OutputPath` to write files; without it the DocModel is returned and nothing is written. |
| [Compare-InforcerEnvironments](#compare-inforcerenvironments) | Compares what the policies of two tenants, baselines or backups configure, setting by setting for every product, and writes an HTML page. Pass `-OutputPath` to write the file; without it the comparison is returned. |
| [Get-InforcerAssessment](#get-inforcerassessment) | Lists available assessments (CIS, Essential Eight, etc.). |
| [Invoke-InforcerAssessment](#invoke-inforcerassessment) | Runs an assessment against one or more tenants. Supports HTML/CSV export. |
| [Get-InforcerReportType](#get-inforcerreporttype) | Lists the report catalog from the Reports API. Cached after first call; supports `-Key`, `-Tag`, and `-OutputFormat` filters. |
| [Invoke-InforcerReport](#invoke-inforcerreport) | Queues a report run, polls until complete, and saves outputs to disk. Use `-NoWait` for async or `-NoSave` to download metadata only. |
| [Get-InforcerReportRun](#get-inforcerreportrun) | Lists report runs (last 7 days, capped at 500). Use `-Wait` with `-RunId` to bypass the 4-minute list propagation lag. |
| [Save-InforcerReportOutput](#save-inforcerreportoutput) | Downloads a report output to disk using the server's `Content-Disposition` filename (or `-FileName`); never overwrites an existing file. Pipeline-friendly for bulk download. |

---

## Personal data

User details (`Get-InforcerUser -UserId`, including the phone numbers and email addresses that `-IncludeAuthenticationMethods` adds), audit events, threats and threat indicators (`Get-InforcerTdrThreat`, `Get-InforcerTdrIndicator`: user names and UPNs), the sign-in and audit log events of `Get-InforcerTdrLog` (user names, UPNs, IP addresses and locations, and what each user did), report outputs and the files written by `Export-InforcerTenantDocumentation`, `Compare-InforcerEnvironments`, `Invoke-InforcerAssessment`, `Invoke-InforcerReport` and `Save-InforcerReportOutput` can contain personal data (names, UPNs, email addresses, IP addresses, sign-in details). The module caches no user or audit data and writes files only where you ask (`-OutputPath`, or the current directory for `Invoke-InforcerReport` and `Save-InforcerReportOutput`). Handle exported files as personal data.

---

## Connect-Inforcer

Establishes a secure connection to the inforcer REST API. There are two parameter sets, and the API version follows from the one you use:

- **ClientCredentials** (`-ClientId`, `-ClientSecret`) uses the current **v1** API. The connection is validated by requesting an OAuth access token; a successful token request is enough (no permission is probed, so any valid client connects). The token lasts 60 minutes and is renewed automatically.
- **ApiKey** (`-ApiKey`) uses the **legacy beta** API. A minimal API call validates the key before returning; on failure (wrong key or endpoint, expired or revoked key) the connection is not established. A key that is valid but lacks the scope for the probe endpoint still connects, with a warning that the key's scopes are unverified. Because inforcer says the legacy API is due to be retired (no date announced), every API-key login prints a warning that advises switching to client credentials.

Secrets and tokens are stored as SecureString only; `-PassThru` never exposes them in plain text. Requests that carry the key, secret or token never follow a redirect: when the API answers with a redirect (HTTP 3xx), the connection fails with `ConnectionValidationFailed` and a message naming the target, so credentials are never sent to another address.

> **Known limit:** after a failed request, `$Error` and your own `-ErrorVariable` still hold PowerShell's transport error record. The module strips the auth header from it, but it keeps the request URL (host, path, tenant id), so review `Format-List * -Force` dumps before sharing them.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called**: API key: `GET /beta/baselines` (validation probe; a key without that scope still connects, with a warning) and a best-effort `GET /beta/reports/types` (primes the report catalog, never fails the login). Client credentials: `POST /oauth/token` and the same best-effort `GET /v1/reports/types`.
**Required API scope(s)**: None (a key that lacks the probe's scope still connects; a client-credentials login only needs a valid client)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|--------------|
| **ApiKey** | Object | Yes (ApiKey set) | API key (string or SecureString), legacy beta API. Alias: `Key`. |
| **ClientId** | String | Yes (ClientCredentials set) | Client ID of an inforcer API client (create it under Configure > REST API in the portal). |
| **ClientSecret** | Object | Yes (ClientCredentials set) | Client secret (string or SecureString). |
| **Region** | String | No | `uk`, `eu`, `us`, `anz`. Default: `uk`. Ignored when `-BaseUrl` is set. |
| **BaseUrl** | String | No | Custom API host, with or without `/api`. Must use `https`; an `http` URL is rejected. When set, `-Region` is ignored. |
| **FetchGraphData** | Switch | No | Also sign in to Microsoft Graph interactively, requesting the read scopes `Directory.Read.All`, `Policy.Read.All` and `DeviceManagementConfiguration.Read.All` (see [Graph enrichment](#graph-integration--fetchgraphdata)). `Export-InforcerTenantDocumentation` and `Compare-InforcerEnvironments -FetchGraphData` reuse that session when it is for the same tenant. Requires the `Microsoft.Graph.Authentication` module, which is not installed automatically: when it is missing, a warning says how to install it and Graph is skipped. |
| **PassThru** | Switch | No | Returns only an independent copy of the session hashtable (no status object, so `$src = Connect-Inforcer ... -PassThru` holds a session usable with `-SourceSession`; earlier versions also returned the status object, which broke that example). Use to capture sessions for cross-account comparison with `Compare-InforcerEnvironments` (sessions of different login types can be mixed). A captured session stays usable after `Disconnect-Inforcer`, which clears only the module's session; remove it when done (`Remove-Variable src`). |

<details>
<summary>Examples</summary>

```powershell
# Client credentials (v1, recommended)
$secret = Read-Host -AsSecureString -Prompt 'Client secret'
Connect-Inforcer -ClientId '<client-id>' -ClientSecret $secret -Region uk

# Legacy API key (beta) - prints the legacy-API warning
Connect-Inforcer -ApiKey "your-api-key" -Region uk

# Capture sessions for cross-account comparison
$src = Connect-Inforcer -ClientId $id1 -ClientSecret $secret1 -Region uk -PassThru
$dst = Connect-Inforcer -ApiKey $key2 -Region eu -PassThru
Compare-InforcerEnvironments -SourceTenantId 'Contoso' -DestinationTenantId 'Fabrikam' -SourceSession $src -DestinationSession $dst
Remove-Variable src, dst   # captured sessions outlive Disconnect-Inforcer
```

</details>

<details>
<summary>Example output</summary>

```
Status      : Connected
Region      : uk
BaseUrl     : https://api-uk.inforcer.com
ConnectedAt : 05-Mar-2025 14:30:00
```

With an API key `BaseUrl` ends in `/api` (`https://api-uk.inforcer.com/api`) and the following warning is written first:

```
WARNING: You connected with an API key, which uses inforcer's legacy beta API. API keys are due to be retired. Switch to an API client: create one in the inforcer portal (Configure > REST API), then run Connect-Inforcer -ClientId <client id> -ClientSecret <client secret> -Region uk. With an API client, pass the Microsoft tenant ID (GUID) or tenant name instead of the numeric tenant id.
```

</details>

---

## Disconnect-Inforcer

Disconnects from the inforcer API and clears the module's session from memory. Sessions captured with `Connect-Inforcer -PassThru` are separate copies and stay usable after Disconnect; remove them when done (`Remove-Variable src, dst`).

<details>
<summary>Endpoints, permissions and schemas</summary>

**Required API scope(s)**: None (session management only; a client-credentials login only needs a valid client)

</details>

No parameters.

<details>
<summary>Example</summary>

```powershell
Disconnect-Inforcer
```

</details>

<details>
<summary>Example output</summary>

When a session was active:

```
Disconnected from Inforcer API.
```

When no session was active:

```
No active session to disconnect.
```

</details>

---

## Test-InforcerConnection

Tests the current API connection by sending a request to the API, and returns `$true` or `$false` so the result can be used as a condition. Requires an active session (run `Connect-Inforcer` first).

Failures — including "no session" — are reported as **warnings**, not errors, so the cmdlet keeps answering the question instead of throwing in scripts that run under `$ErrorActionPreference = 'Stop'`.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/baselines`
**Required API scope(s) (API key, beta)**: `Baselines.Read` (or `Tenants.Read`)
**Endpoints on v1**: `GET /v1/baselines`
**Required API client permission(s) (v1)**: Baselines *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

</details>

A key or API client without that permission makes the test return `False` with a warning, even though the session itself works.

No parameters.

<details>
<summary>Example</summary>

```powershell
Connect-Inforcer -ClientId $env:INFORCER_CLIENT_ID -ClientSecret (ConvertTo-SecureString $env:INFORCER_CLIENT_SECRET -AsPlainText -Force) -Region uk
Test-InforcerConnection
```

```powershell
# Reconnect only when the current session is dead
if (-not (Test-InforcerConnection)) { Connect-Inforcer -ClientId $id -ClientSecret $secret -Region uk }
```

</details>

<details>
<summary>Example output</summary>

Returns `True`; the following is written to the host:

```
SUCCESS! Connection is working.
```

With no active session it returns `False` and writes a warning:

```
WARNING: Not connected. To connect, run: Connect-Inforcer -ClientId <ClientId> -ClientSecret <ClientSecret> -Region <uk|eu|us|anz>
```

</details>

---

## Get-InforcerTenant

Retrieves tenant information. Optionally filter by `-TenantId` (Microsoft Tenant ID GUID or tenant name; the numeric Client Tenant ID only with an API key). Licenses are shown as a comma-separated string; `PolicyDiff` shows policy change info when the API provides it.

- **Both logins:** the list holds every field (licenses, `SecureScore`, `IsBaseline`, tags, alignment summaries, `LastBackupTimestamp`).
- **Client-credentials login (v1):** `ClientTenantId` does not exist. `-TenantId` loads the tenant's own record, which adds `AuthenticationMode`; `-TenantId <GUID>` makes only that one call, a name is first looked up in the tenant list.
- **`-TenantId` always returns the current record:** with an API key the tenant list is fetched once per call (piped tenants share that fetch); with client credentials the tenant is fetched by id.
- **Subscriptions (client credentials only):** `-IncludeSubscriptions` adds `subscriptions`, the tenant's licences with their `skuId` (for `Set-InforcerUser -AddLicense`), name, status and seats (`units.enabled`, `units.consumed`, `units.available`, ...). One extra request per tenant; with an API key it stops with `RequiresApiClient`. A tenant whose subscriptions cannot be read is still returned, without `subscriptions`, next to the error.
- **JSON:** with client credentials `-OutputType JsonObject` is always a JSON array, also for one tenant. With an API key a single tenant is a bare JSON object, as in 0.8.0.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/tenants`
**Required API scope(s) (API key, beta)**: `Tenants.Read`
**Endpoints on v1**: `GET /v1/tenants`; `-TenantId <GUID>` calls only `GET /v1/tenants/{msTenantId}` (a name also reads the tenant list); `-IncludeSubscriptions` adds `GET /v1/tenants/{msTenantId}/subscriptions` per tenant
**Required API client permission(s) (v1)**: Tenants *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Output schema**: [Tenant](./API-REFERENCE.md#tenant) — includes `licenses`, `PolicyDiff`; with `-IncludeSubscriptions` also `subscriptions` ([Subscription](./API-REFERENCE.md#subscription))

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|--------------|
| **Format** | String | No | `Raw` (default). |
| **TenantId** | Object | No | Filter to this tenant: Microsoft tenant ID (GUID), tenant name or DNS name; numeric Client Tenant ID with an API key only. Aliases: `ClientTenantId`, `MsTenantId`. |
| **IncludeSubscriptions** | Switch | No | Adds `subscriptions` (licences with `skuId` and free seats). API client login only. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. JSON uses Depth 100. |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerTenant
Get-InforcerTenant | Where-Object IsBaseline
Get-InforcerTenant -TenantId 'Contoso'
Get-InforcerTenant -TenantId 102            # API key only (numeric Client Tenant ID)
# Licences of Contoso with a free seat (client credentials only)
(Get-InforcerTenant -TenantId 'Contoso' -IncludeSubscriptions).subscriptions | Where-Object { $_.units.available -gt 0 } | Select-Object name, skuId, @{ n = 'free'; e = { $_.units.available } }
Get-InforcerTenant -OutputType JsonObject
```

</details>

<details>
<summary>Example output — list of tenants (API key; client credentials has no ClientTenantId)</summary>

```
ClientTenantId      : 101
MsTenantId          : 00000000-0000-0000-0000-000000000001
TenantFriendlyName  : Contoso Ltd
TenantDnsName       : contoso.onmicrosoft.com
licenses            : PREMIUM, INTUNE
SecureScore         : 85
IsBaseline          : True
LastBackupTimestamp : 2025-03-01T10:00:00Z

ClientTenantId      : 102
MsTenantId          : 00000000-0000-0000-0000-000000000002
TenantFriendlyName  : Fabrikam Inc
TenantDnsName       : fabrikam.onmicrosoft.com
licenses            : PREMIUM
SecureScore         : 72
IsBaseline          : False
LastBackupTimestamp : 2025-03-01T09:00:00Z
```

The default view shows 8 key properties. Use `| Select-Object *` to see all properties including `alignmentSummaries`, `policyDiff`, `tags`, and `recentChanges`.

</details>

### Example output — single tenant with -TenantId

Same shape as one of the objects above (one tenant). With client credentials it has no `ClientTenantId` and adds `AuthenticationMode`.

<details>
<summary>Example output — free seats with -IncludeSubscriptions</summary>

```
name                     skuId                                free
----                     -----                                ----
Microsoft 365 E5         00000000-0000-0000-0000-0000000000c1    5
Exchange Online (Plan 1) 00000000-0000-0000-0000-0000000000c2   12
```

</details>

---

## Get-InforcerBaseline

Retrieves baseline groups and their members. Optionally filter by `-TenantId` (owner or member).

**Pipeline:** piped tenants (for example `Get-InforcerTenant | Get-InforcerBaseline`) are handled one by one; each result gets a `TenantId` property naming its tenant, and `-OutputType JsonObject` returns one JSON array for all of them. Calls without pipeline input are unchanged. Baselines are read once per call; a baseline shared by several piped tenants is returned once per tenant, and an identical (tenant, baseline) pair never repeats.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/baselines` — plus `GET /beta/tenants` when `-TenantId` is a GUID or name (resolution).
**Required API scope(s) (API key, beta)**: `Baselines.Read` + `Tenants.Read`†
**Endpoints on v1**: `GET /v1/baselines` (+ `GET /v1/tenants` for a tenant name)
**Required API client permission(s) (v1)**: Baselines + Tenants (only for a tenant name) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Output schema**: [BaselineGroup](./API-REFERENCE.md#baselinegroup) — includes `members`, `items`, alignment thresholds

> † `Tenants.Read` is only needed when `-TenantId` is a GUID or tenant name. A numeric `-TenantId` (API key) or no `-TenantId` needs no tenant lookup.

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|--------------|
| **Format** | String | No | `Raw` (default). |
| **TenantId** | Object | No | Filter baselines where this tenant is owner or member (Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only). Aliases: `ClientTenantId`, `MsTenantId`. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. |

<details>
<summary>Example</summary>

```powershell
Get-InforcerBaseline
Get-InforcerBaseline -TenantId 'Contoso'
Get-InforcerBaseline -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
BaselineName         : Production baseline
BaselineId           : bg-001
Owner                : Contoso Ltd
OwnerTenantId        : 101
Members              : Fabrikam (102), Tailspin (103)
AlignedThreshold     : 80
SemiAlignedThreshold : 60
Mode                 : Standard
```

Use `| Select-Object *` to see all properties including `autoAddNewPolicies`, `isComplete`, `isShared`, and `items`.

</details>

---

## Get-InforcerTenantPolicies

Retrieves policies for a specified tenant. TenantId accepts a Microsoft Tenant ID (GUID) or tenant name (also a numeric Client Tenant ID with an API key). With client credentials, policy types inforcer could not read are named in one warning. It reads the tenant's current policies from Microsoft; `Get-InforcerPolicySnapshot` (API client) reads inforcer's stored copy instead, faster and across tenants.

**Pipeline:** piped tenants (for example `Get-InforcerTenant | Get-InforcerTenantPolicies`) are handled one by one; each result gets a `TenantId` property naming its tenant, and `-OutputType JsonObject` returns one JSON array for all of them. Calls without pipeline input are unchanged.

> **v1:** the cmdlet writes a warning when the response lists `failedPolicyTypes` (a partial result: the types inforcer could not read, with the reason). Beta leaves such types out without a warning. Policy `Id` is the Microsoft policy ID on v1 and the inforcer ID on beta.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/tenants/{tenantId}/policies` — plus `GET /beta/tenants` when `-TenantId` is a GUID or name (used by `Resolve-InforcerTenantId` to look up the numeric `clientTenantId`).
**Required API scope(s) (API key, beta)**: `tenants.policies.Read` + `Tenants.Read` *(the `Tenants.Read` part can be skipped if `-TenantId` is always passed as a numeric Client Tenant ID — no lookup needed)*
**Endpoints on v1**: `GET /v1/tenants/{msTenantId}/policies` (a GUID needs no lookup; a tenant name also calls `GET /v1/tenants`)
**Required API client permission(s) (v1)**: Policies + Tenants (only when `-TenantId` is a tenant name) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Output schema**: [Policy](./API-REFERENCE.md#policy) — includes `product`, `platform`, `policyData`, `tags`

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|--------------|
| **Format** | String | No | `Raw` (default). |
| **TenantId** | Object | Yes | Tenant to get policies for (Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only). Aliases: `ClientTenantId`, `MsTenantId`. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. JSON uses Depth 100. |

<details>
<summary>Example</summary>

```powershell
Get-InforcerTenantPolicies -TenantId 'Contoso'
Get-InforcerTenantPolicies -TenantId 101            # API key only (numeric Client Tenant ID)
Get-InforcerTenantPolicies -TenantId "00000000-0000-0000-0000-000000000003" -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
PolicyName     : Require MFA for admins
Product        : Entra
PrimaryGroup   : Conditional Access
SecondaryGroup : Policies
Platform       : All
ReadOnly       : False
Tags           : IAM - Core, Tier 1
PolicyData     : {"displayName":"Require MFA for admins","state":"enabled",...}

PolicyName     : Block legacy auth
Product        : Entra
PrimaryGroup   : Conditional Access
SecondaryGroup : Policies
Platform       : All
ReadOnly       : False
Tags           :
PolicyData     : {"displayName":"Block legacy auth","state":"enabled",...}
```

The default view shows 8 key properties (`PolicyData` as compact JSON). Use `| Select-Object *` to see all properties including the policy `id`, the full `policyData` and raw API fields.

</details>

---

## Get-InforcerBaselinePolicies

Gets every policy in a baseline with its settings, for your own baselines and those shared with you. No tenant has to be aligned to the baseline and nothing has to be deployed. The output has the property names of `Get-InforcerTenantPolicies`. It reads inforcer's stored copy (`lastVerifiedTimestamp` gives the age) and has no assignments.

With `-OutputPath` the policies are saved to one JSON file, `baseline-<name>-<date>.json`, that `Compare-InforcerEnvironments` can read later. The file holds the full configuration, including scripts: store it as confidential. inforcer leaves out policies the API client may not read without saying so, so compare the number of policies per product, shown after saving, with the inforcer portal.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: none
**Required API scope(s) (API key, beta)**: not available with an API key (`RequiresApiClient`)
**Endpoints on v1**: `POST /v1/policySnapshots/search`, `POST /v1/policySnapshots/policyData`; `GET /v1/baselines` only for a baseline name
**Required API client permission(s) (v1)**: Backup & Restore, Intune Assignments, Policies, Baselines (names only) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|--------------|
| **Format** | String | No | `Raw` (default). |
| **BaselineId** | String | Yes | Baseline GUID or name. Accepts `Get-InforcerBaseline` from the pipeline. |
| **OutputPath** | String | No | Folder to save the backup in. An existing file is never overwritten. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. |

```powershell
Get-InforcerBaselinePolicies -BaselineId 'Contoso Baseline'
Get-InforcerBaselinePolicies -BaselineId 'Contoso Baseline' -OutputPath ./backup
Get-InforcerBaseline | Get-InforcerBaselinePolicies -OutputPath ./backup
```

---

## Get-InforcerPolicySnapshot

Searches inforcer's latest snapshot of each policy across the tenants you pass, or every tenant the API client may read. Each snapshot holds the policy's name, type and category (`product`, `primaryGroup`, `secondaryGroup`, `platform`, `operatingSystem`), when inforcer last saw it change and last verified it, its own `tags`, the `baselineTags` it takes from its tenant's baselines and the `baselines` it belongs to. With `-IncludePolicyData` it also adds the policy's settings (the JSON inforcer captured, without assignments). Unlike `Get-InforcerTenantPolicies` with an API client, it returns Intune policies. It reads the copy inforcer stored at its last backup, not Microsoft, so it is faster than `Get-InforcerTenantPolicies` and searches across tenants, but a policy changed since then shows its earlier state; `lastVerifiedTimestamp` gives the age of each snapshot.

Every filter is optional. Text filters match the whole value and ignore case; an unknown `-PolicyTypeName` is an error (`400`), an unknown category value returns nothing. Several values in one filter match any of them; different filters must all match. Piped tenants are searched in one request. Snapshots come grouped by tenant, in no particular order. Policies the API client may not read are left out without an error, so a missing product can be a permission gap. Needs a login with an API client; with an API key it stops with `RequiresApiClient`.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: none (not available on the beta API).
**Required API scope(s) (API key, beta)**: not available with an API key.
**Endpoints on v1**: `POST /v1/policySnapshots/search` (every page), with `-IncludePolicyData` also `POST /v1/policySnapshots/policyData` per 25 snapshots (+ `GET /v1/tenants` for a tenant name, `GET /v1/baselines` for a baseline name)
**Required API client permission(s) (v1)**: Tenants > Backup & Restore: View (sets the tenants searched); within each tenant Intune policies also need Tenants > Intune Assignments: View and every other product Tenants > Policies: View (named in the spec) + Tenants (only for a tenant name) + Baselines (only for a baseline name)

**Response schema**: [PolicySnapshot](./API-REFERENCE.md#policysnapshot)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **Format** | String | No | `Raw` (default). |
| **TenantId** | Object | No | Only snapshots of these tenants: Microsoft tenant ID (GUID) or tenant name. Leave it out to search every tenant; a `-TenantId` with only empty values is refused (`InvalidTenantId`), an empty value next to others is skipped, and an empty pipeline returns nothing. At most 1000 tenants per search, as the API allows; more is refused (`TooManyTenants`). Aliases: `ClientTenantId`, `MsTenantId`. Supports pipeline input by property name. |
| **BaselineId** | String[] | No | Only policies in at least one of these baselines: baseline GUID or name (up to 100). Only a baseline tenant's policies belong to baselines; can trail a change to a baseline by up to a day. |
| **Tag** | String[] | No | Only policies with at least one of these policy tags in their own tenant. |
| **BaselineTag** | String[] | No | Only policies with at least one of these tags taken from their tenant's baselines. |
| **PolicyTypeName** | String | No | Only this policy type, by inforcer's full name (`policyTypeName` in `Get-InforcerTenantPolicies`), such as `Conditional Access Policy`. An unknown name is an error. |
| **Product** | String | No | Only this product, such as `Intune` or `Entra`. |
| **PrimaryGroup** | String | No | Only this primary group, such as `Windows` or `Conditional Access`. |
| **SecondaryGroup** | String | No | Only this secondary group, such as `Settings Catalog`. |
| **Platform** | String | No | Only this platform. |
| **OperatingSystem** | String | No | Only this operating system, such as `Windows 10` or `MacOS`. |
| **IncludePolicyData** | Switch | No | Adds each policy's JSON as `policy` (as inforcer last captured it, without assignments), 25 snapshots per request. Snapshots without JSON are named in a warning. Collects all snapshots first. |
| **MaxResults** | Int | No | Stop after this many snapshots. `0` = no limit (default). |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject` (a JSON array, Depth 100; a failed search page writes its error and returns no JSON). |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerPolicySnapshot -TenantId 'Contoso' -Product Intune
Get-InforcerPolicySnapshot -PolicyTypeName 'Conditional Access Policy' | Group-Object msTenantId | Select-Object Name, Count
Get-InforcerPolicySnapshot -BaselineId 'Contoso Baseline' -BaselineTag Pilot
Get-InforcerPolicySnapshot -TenantId 'Contoso' -PolicyTypeName 'Conditional Access Policy' -IncludePolicyData | ForEach-Object { $_.policy.state }
Get-InforcerPolicySnapshot -TenantId 'Contoso' -OutputType JsonObject | Set-Content snapshots.json
```

</details>

<details>
<summary>Example output</summary>

```
Name                  : Win - Experience - U - OneDrive
PolicyTypeName        : Intune Configuration Policies
Product               : Intune
Category              : Windows / Settings Catalog
OperatingSystem       : Windows 10
MsTenantId            : 00000000-0000-0000-0000-000000000001
Tags                  :
BaselineTags          : Pilot
Baselines             : Contoso Baseline
LastChangedTimestamp  : 25/06/2026 23:17:31
LastVerifiedTimestamp : 16/12/2026 07:20:09
```

`FriendlyName` shows only when set. `id`, `policyId`, `platform` and the full `tags`, `baselineTags` and `baselines` objects stay on the object (`| Select-Object *`).

</details>

---

## Get-InforcerSharePointSite

Lists a tenant's SharePoint sites (subsites among them) and OneDrives as inforcer last scanned them: title, URL, type, whether it is a subsite, hub site or connected to Teams, storage, whether it allows external sharing, and inforcer's counts of permission exceptions (items that break inheritance), sharing links, links anyone can use, guests and people with access. Counts and details are empty until inforcer has scanned the site. OneDrives are listed only when the API client holds the OneDrive view permission on the tenant; otherwise a warning says they were left out. A tenant that is not enrolled for SharePoint scans is not found; one whose first scan has not finished is a `409`. Needs a login with an API client; with an API key it stops with `RequiresApiClient`.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: none (not available on the beta API).
**Required API scope(s) (API key, beta)**: not available with an API key.
**Endpoints on v1**: `GET /v1/tenants/{msTenantId}/sharePoint/sites` (every page) (+ `GET /v1/tenants` for a tenant name)
**Required API client permission(s) (v1)**: not named in the spec *(unconfirmed)*; OneDrives also need `tenants:onedrive:view` + Tenants (only for a tenant name)

**Response schema**: [SharePointSite](./API-REFERENCE.md#sharepointsite)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **Format** | String | No | `Raw` (default). |
| **TenantId** | Object | Yes | Microsoft tenant ID (GUID) or tenant name. Aliases: `ClientTenantId`, `MsTenantId`. Supports pipeline input by property name; piped tenants are listed in turn and each site gets a `TenantId`. |
| **Search** | String | No | Only sites whose title or URL contains this text (ignoring case, up to 256 characters). |
| **SiteType** | String | No | `team`, `communication`, `other` or `onedrive`. Sites whose type is not read yet are left out. |
| **MaxResults** | Int | No | Stop after this many sites per tenant. `0` = no limit (default). |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject` (a JSON array, Depth 100). |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerSharePointSite -TenantId 'Contoso'
Get-InforcerSharePointSite -TenantId 'Contoso' | Where-Object anyoneLinkCount -gt 0 | Sort-Object anyoneLinkCount -Descending | Select-Object title, url, anyoneLinkCount
Get-InforcerSharePointSite -TenantId 'Contoso' -SiteType team -Search finance
Get-InforcerSharePointSite -TenantId 'Contoso' -OutputType JsonObject | Set-Content sites.json
```

</details>

<details>
<summary>Example output</summary>

```
Title                : Finance
Url                  : https://contoso.sharepoint.com/sites/Finance
SiteType             : team
Subsite              : False
TeamsConnected       : True
ExternalSharing      : True
ExceptionCount       : 14
LinkCount            : 9
AnyoneLinkCount      : 2
GuestCount           : 3
UsersWithAccessCount : 41
StorageUsedGB        : 12.37
LastScannedAt        : 16/12/2026 03:12:40
```

`StorageUsedGB` shows only when set (not for a subsite). `id`, `sharePointSiteId`, `hubSite`, `createdAt`, `lastActivityAt` and the quota stay on the object (`| Select-Object *`).

</details>

---

## Get-InforcerAlignmentDetails

Retrieves alignment scores or detailed alignment data. **Format Table** (default): one row per alignment with columns below. **Format Raw**: raw API response. Optional `-TenantId` and `-Tag` filter the table. With `-BaselineId`, retrieves detailed per-policy alignment data. When `-BaselineId` is used without `-TenantId`, the first member tenant is queried (baseline policies are identical across all members).

**Pipeline:** piped tenants are collected and the scores, tenant list and baselines are read once per call, so rows never repeat; with `-BaselineId` each distinct tenant gets one detail call. Each result gets a `TenantId` property naming its tenant, and `-OutputType JsonObject` returns one JSON array. With client credentials the table's JSON is always an array, also for one row (with an API key one row is a bare object, as in 0.8.0).

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/baselines`, `GET /beta/alignmentScores`, `GET /beta/tenants`, `GET /beta/tenants/{tenantId}/alignmentDetails`
**Required API scope(s) (API key, beta)**: `Baselines.Read` + `AlignmentScores.Read` + `Tenants.Read` + `tenants.policies.Read`
**Endpoints on v1**: `GET /v1/baselines`, `GET /v1/alignmentScores`, `GET /v1/tenants`, `GET /v1/tenants/{msTenantId}/alignmentDetails`
**Required API client permission(s) (v1)**: Baselines + Align + Tenants *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Output schema**: [AlignmentScore](./API-REFERENCE.md#alignmentscore) — includes `score`, `baselineGroupId`, `lastComparisonDateTime`

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|--------------|
| **Format** | String | No | `Table` (default) or `Raw`. |
| **TenantId** | Object | No | Filter to this tenant (Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only). Aliases: `ClientTenantId`, `MsTenantId`. When used with `-BaselineId`, queries that specific tenant. |
| **BaselineId** | String | No | Baseline GUID or friendly name. When used alone (without `-TenantId`), queries the first member tenant (baseline policies are identical across members). |
| **Tag** | String | No | When Format is Table (without `-BaselineId`), filter to tenants with tag containing this value (case-insensitive). No match returns no rows and a warning. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. JSON uses Depth 100. |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerAlignmentDetails
Get-InforcerAlignmentDetails -Format Raw -OutputType JsonObject
Get-InforcerAlignmentDetails -TenantId 'Contoso' -Tag Production
Get-InforcerAlignmentDetails -BaselineId "Provision M365"
Get-InforcerAlignmentDetails -TenantId 'Contoso' -BaselineId "Provision M365"
Get-InforcerAlignmentDetails -TenantId 'Contoso' -BaselineId "00000000-0000-0000-0000-000000000004" -Format Raw
```

</details>

<details>
<summary>Example output — Format Table (summary)</summary>

```
Tenant                 : Contoso
TenantId               : 101
AlignmentScore         : 100
BaselineName           : Inforcer Blueprint Baseline - Tier 0 - Initiate
LastComparisonDateTime : 2026-03-26T22:03:07Z

Tenant                 : Fabrikam Inc
TenantId               : 102
AlignmentScore         : 98.9
BaselineName           : Inforcer Blueprint Baseline - Tier 1 - Foundations
LastComparisonDateTime : 2026-03-26T21:58:41Z
```

`TenantId` is the numeric Client Tenant ID with an API key and the Microsoft tenant ID (GUID) with client credentials. Pipe to `Format-Table` for a table.

</details>

<details>
<summary>Example output — Format Table with -TenantId and -BaselineId (detail)</summary>

A metrics summary is written to the host, not the pipeline:

```
  Tenant: Contoso (101)
  Alignment Score: 100 | Total: 27 | Aligned: 27 | Accepted Deviation: 0 | Unaccepted Deviation: 0 | Recommended: 0 | Customer Only: 0
  Completed: 2026-03-26T22:03:07Z
```

The pipeline returns one object per policy (so `| Select-Object -First 1` is a policy row; use `-Format Raw` to get the metrics as an object):

```
PolicyName             : Power BI Pro
AlignmentStatus        : Aligned
Product                : M365 Admin Center
PrimaryGroup           : Self-Service Trials and Purchases
SecondaryGroup         : Products
InforcerPolicyTypeName : Self Service
Tags                   : Provision M365, Tier 1

PolicyName             : Enable guest self-service sign up via user flows
AlignmentStatus        : Unaccepted Deviation
Product                : Entra
PrimaryGroup           : Settings
SecondaryGroup         : All
InforcerPolicyTypeName : Entra
Tags                   : IAM - Core, Secure Collaboration, Provision M365, Tier 1
```

Possible `AlignmentStatus` values: `Aligned`, `Unaccepted Deviation`, `Accepted Deviation`, `Recommended From Baseline`, `Existing Customer Policy`.

</details>

### Example output — Format Raw with -OutputType JsonObject

A JSON string (array of objects) with properties such as `tenantId`, `tenantFriendlyName`, `score`, `baselineGroupId`, `baselineGroupName`, `lastComparisonDateTime`. Depth 100. When using `-BaselineId`, the JSON contains the full alignment detail including `metrics`, `alignment`, and `completedAt`.

---

## Get-InforcerAuditEvent

Retrieves audit events from the inforcer API. Supports optional `-EventType`, `-DateFrom`, `-DateTo`, `-User`, `-PageSize`, and `-MaxResults`.

> **v1:** events have no `ClientId` or `Message`. v1 lists only the event types a partner can see, including the API client events (`apiClientCreate`, `apiClientTokenReject`, ...); beta also lists internal types and types still in development.

> **Personal data:** events carry user names, UPNs and IP addresses. See [Personal data](#personal-data).

Without `-EventType` one search covers every event type (both logins), and events come back in the API's order; `-MaxResults` returns the first events of that order. All `-EventType` values go in one search.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `POST /beta/auditEvents/search` (paged)
**Required API scope(s) (API key, beta)**: `Audit.Read` *(not in the API team's published scope→route mapping — the route `/beta/auditEvents/search` is unmapped; `Audit.Read` is the assumed scope based on naming. Confirm with inforcer API team.)*
**Endpoints on v1**: `POST /v1/auditEvents/search` (paged)
**Required API client permission(s) (v1)**: Activity *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Output schema**: [AuditEvent](./API-REFERENCE.md#auditevent) — includes `eventType`, `timestamp`, flattened metadata fields

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **Id** | String | No | Retrieve a specific audit event by its event ID (GUID). Searches all event types and filters client-side. |
| **CorrelationId** | String | No | Retrieve all audit events sharing this correlation ID. Searches all event types and filters client-side. |
| **EventType** | String[] | No | Event types to include. Tab completion with supported event types. Omit for all types. |
| **DateFrom** | DateTime | No | Start of date/time range (inclusive). |
| **DateTo** | DateTime | No | End of date/time range (inclusive). |
| **User** | String | No | Filter events server-side by this user (matches the `user` field in the API request body). |
| **PageSize** | Int | No | Page size per API request. Default: 100. |
| **MaxResults** | Int | No | Max events to return. 0 = no limit. Default: 0. |
| **Format** | String | No | `Raw` (default). |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. JSON uses Depth 100. |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerAuditEvent
Get-InforcerAuditEvent -DateFrom (Get-Date).AddDays(-7) -DateTo (Get-Date)
Get-InforcerAuditEvent -EventType authentication,failedAuthentication -DateFrom $from -DateTo $to
Get-InforcerAuditEvent -User admin@contoso.com -DateFrom (Get-Date).AddDays(-30)
Get-InforcerAuditEvent -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
Id              : 00000000-0000-0000-0000-000000000010
EventType       : authentication
Code            : USER_SIGNIN_SUCCESS
User            : admin@contoso.com
Timestamp       : 2025-03-05T14:25:00Z
Message         : User signed in successfully
ClientIpv4      : 192.168.1.1
UserName        : admin@contoso.com
UserDisplayName : Admin User

Id              : 00000000-0000-0000-0000-000000000011
EventType       : failedAuthentication
Code            : USER_SIGNIN_FAILED
User            : unknown
Timestamp       : 2025-03-05T14:20:00Z
Message         : Invalid credentials
ClientIpv4      :
UserName        :
UserDisplayName :
```

The default view shows 9 key properties. Use `| Select-Object *` to see all properties including `correlationId`, `clientId`, `relType`, `relId`, and `ClientIpv6`.

</details>

---

## Get-InforcerUser

Retrieves users from an inforcer tenant. Without `-UserId`, returns a paginated list of user summaries with optional search filtering. With `-UserId`, returns the full user detail including groups, roles, devices, and risk information. Add `-IncludeAuthenticationMethods` (API client only) to get the sign-in methods the user has registered as `authenticationMethods`, and `-IncludeMailbox` (API client only) to get their Exchange Online mailbox as `mailbox`.

> **Personal data:** `-UserId` returns a full personal record; `-IncludeAuthenticationMethods` adds phone numbers and email addresses; `-IncludeMailbox` adds automatic reply texts, forwarding targets and who can read the mailbox. See [Personal data](#personal-data).

> **v1:** the list view returns `Groups` and `Roles` as counts (`groupCount`/`roleCount` mapped to those names), not arrays; `-UserId` returns the full record.

**Pipeline:** piped tenants (for example `Get-InforcerTenant | Get-InforcerUser`) are handled one by one; each result gets a `TenantId` property naming its tenant, and `-OutputType JsonObject` returns one JSON array for all of them. Calls without pipeline input are unchanged.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/tenants/{tenantId}/users` (list) or `GET /beta/tenants/{tenantId}/users/{userId}` (detail) — plus `GET /beta/tenants` when `-TenantId` is a GUID or name (resolution).
**Required API scope(s) (API key, beta)**: `Tenants.Users.Read` + `Tenants.Read` *(the `Tenants.Read` part can be skipped if `-TenantId` is always passed as a numeric Client Tenant ID — no lookup needed)*
**Endpoints on v1**: `GET /v1/tenants/{msTenantId}/users[/{userId}]`, `GET /v1/tenants/{msTenantId}/users/{userId}/authenticationMethods` (with `-IncludeAuthenticationMethods`), `GET /v1/tenants/{msTenantId}/users/{userId}/mailbox`, `.../mailbox/autoReply`, `.../mailbox/permissions`, `.../mailbox/calendarAccess`, `.../mailbox/mailGroups`, `.../mailbox/inboxRules` (with `-IncludeMailbox`)
**Required API client permission(s) (v1)**: User & Group Management + Tenants (only for a tenant name) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Output schemas**: [UserSummary](./API-REFERENCE.md#usersummary) (list) | [User](./API-REFERENCE.md#user) (detail) | [UserAuthenticationMethod](./API-REFERENCE.md#userauthenticationmethod) (`authenticationMethods`) | [Mailbox](./API-REFERENCE.md#mailbox) (`mailbox`)

</details>

| Parameter | Type | Mandatory | ParameterSet | Description |
|-----------|------|-----------|--------------|-------------|
| **Format** | String | No | Both | `Raw` (default). |
| **TenantId** | Object | Yes | Both | Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only. Aliases: `ClientTenantId`, `MsTenantId`. Supports pipeline input. |
| **Search** | String | No | List | Server-side search filter for the user list. |
| **MaxResults** | Int | No | List | Max users to return. 0 = no limit. Default: 0. |
| **UserId** | String | Yes | ById | The user ID (GUID) to retrieve full details for. |
| **IncludeAuthenticationMethods** | Switch | No | ById | Adds `authenticationMethods`: the user's registered sign-in methods (password, phone, Microsoft Authenticator, passkey, ...), one extra request. Passwords and Temporary Access Pass codes are never returned. Needs an API client; an API key stops with `RequiresApiClient`. |
| **IncludeMailbox** | Switch | No | ById | Adds `mailbox`: type, size, archive, litigation hold, email addresses, `hiddenFromAddressList`, forwarding and `mailApps`, plus `autoReply`, `permissions`, `unreadPermissions`, `calendarAccess`, `mailGroups` and `inboxRules` (six extra requests). `$null` when the user has no mailbox. A mailbox Exchange took offline (the user has no licence with Exchange Online) gives the error `Mailbox offline` and leaves `mailbox` out. Needs an API client. |
| **OutputType** | String | No | Both | `PowerShellObject` (default) or `JsonObject`. JSON uses Depth 100. |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerUser -TenantId 'Contoso'
Get-InforcerUser -TenantId 'Contoso' -Search "Adele"
Get-InforcerUser -TenantId 'Contoso' -MaxResults 50
Get-InforcerUser -TenantId 'Contoso' -UserId "00000000-0000-0000-0000-000000000005"
(Get-InforcerUser -TenantId 'Contoso' -UserId "00000000-0000-0000-0000-000000000005" -IncludeAuthenticationMethods).authenticationMethods
# Where the mail goes: forwarding and inbox rules that send mail outside the tenant
$mailbox = (Get-InforcerUser -TenantId 'Contoso' -UserId "00000000-0000-0000-0000-000000000005" -IncludeMailbox).mailbox
$mailbox.forwarding; $mailbox.inboxRules | Where-Object forwardsExternally
Get-InforcerTenant -TenantId 'Contoso' | Get-InforcerUser
Get-InforcerUser -TenantId 'Contoso' -OutputType JsonObject
```

</details>

<details>
<summary>Example output — List (UserSummary)</summary>

```
DisplayName      : Jane Doe
UserPrincipalName : jane.doe@contoso.onmicrosoft.com
UserType         : Member
Department       : Retail
AssignedLicenses : {@{sku=SPB; name=Microsoft 365 Business Premium; ...}}
IsGlobalAdmin    : False
IsMfaCapable     : False
```

</details>

<details>
<summary>Example output — Detail (User)</summary>

```
DisplayName      : Jane Doe
UserPrincipalName : jane.doe@contoso.onmicrosoft.com
UserType         : Member
Department       : Retail
Mail             : jane.doe@contoso.onmicrosoft.com
AccountEnabled   : True
IsGlobalAdmin    : False
IsCloudOnly      : True
IsMfaRegistered  : False
RiskLevel        :
```

</details>

<details>
<summary>Example output — authentication methods</summary>

```powershell
(Get-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -IncludeAuthenticationMethods).authenticationMethods |
    Format-Table type, displayName, phoneType, deletable, createdDateTime
```

```
type                   displayName phoneType deletable createdDateTime
----                   ----------- --------- --------- ---------------
password                                         False 01/09/2026 09:00:00
phone                              mobile         True
microsoftAuthenticator Contoso Phone              True 02/09/2026 10:15:00
```

</details>

<details>
<summary>Example output — mailbox</summary>

```powershell
(Get-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -IncludeMailbox).mailbox
```

```
displayName           : Jo Bloggs
type                  : user
emailAddresses        : {@{address=jo.bloggs@contoso.com; primary=True}, @{address=jo@contoso.com; primary=False}}
onPremisesSyncEnabled : False
hiddenFromAddressList : False
litigationHold        : False
size                  : @{usedBytes=1073741824; itemCount=5120; quotaBytes=53687091200}
archive               :
forwarding            : @{enabled=False; recipientUserId=; recipientDisplayName=; smtpAddress=; keepCopy=False}
mailApps              : @{outlookWeb=True; outlookDesktop=True; outlookMac=True; exchangeWebServices=; imap=False; pop=False; outlookApp=True; otherMailApps=True}
autoReply             : @{status=disabled; externalAudience=none; internalReplyMessage=; externalReplyMessage=; scheduledStartDateTime=; scheduledEndDateTime=; simplified=False}
permissions           : {@{permission=fullAccess; trusteeId=00000000-0000-0000-0000-000000000006; displayName=Sam Taylor; inherited=False}}
unreadPermissions     : {}
calendarAccess        : {@{trusteeId=00000000-0000-0000-0000-000000000006; displayName=Sam Taylor; role=reviewer}}
mailGroups            : {@{id=00000000-0000-0000-0000-0000000000c1; displayName=Sales; mail=sales@contoso.com; type=distributionList}}
inboxRules            : {}
```

</details>

---

## New-InforcerUser

Creates a Microsoft Entra user in a tenant. Needs a login with an API client (`Connect-Inforcer -ClientId -ClientSecret`); with an API key it stops with the error `RequiresApiClient`, because the beta API cannot create users.

The user can sign in by default and must change the password at the first sign-in. `-MailNickname` defaults to the part of `-UserPrincipalName` before the `@`. The password must meet the tenant's password policy; it is sent only in the request body and never written to verbose output. `Get-InforcerUser` can take a few seconds to show the new user, until Microsoft Entra has it everywhere. Supports `-WhatIf` and `-Confirm`.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: none (not available on the beta API).
**Required API scope(s) (API key, beta)**: not available with an API key.
**Endpoints on v1**: `POST /v1/tenants/{msTenantId}/users` (+ `GET /v1/tenants` for a tenant name)
**Required API client permission(s) (v1)**: User & Group Management (write) + Tenants (only for a tenant name) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Output schema**: [CreatedUser](./API-REFERENCE.md#createduser), with `TenantId`, `displayName` and `userPrincipalName` added.

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **TenantId** | Object | Yes | Microsoft tenant ID (GUID) or tenant name. Aliases: `ClientTenantId`, `MsTenantId`. Supports pipeline input by property name. |
| **DisplayName** | String | Yes | The name shown for the user. |
| **UserPrincipalName** | String | Yes | The sign-in name, such as `jo.bloggs@contoso.com`. The domain must be verified in the tenant. |
| **Password** | SecureString | Yes | The initial password. |
| **MailNickname** | String | No | The mail alias. Default: the part of `-UserPrincipalName` before the `@`. |
| **ForceChangePasswordNextSignIn** | Bool | No | Whether the user must change the password at the first sign-in. Default: `$true`. |
| **AccountEnabled** | Bool | No | Whether the user can sign in. Default: `$true`. |
| **GivenName**, **Surname**, **JobTitle**, **Department**, **OfficeLocation**, **StreetAddress**, **City**, **State**, **PostalCode**, **Country**, **MobilePhone**, **PreferredLanguage**, **CompanyName**, **EmployeeId**, **EmployeeType**, **Mail** | String | No | Profile fields, sent as given. |
| **UsageLocation** | String | No | Two-letter country code (ISO 3166) where the user's licences are used, such as `GB`. Needed before licences can be assigned. |
| **BusinessPhones** | String[] | No | Business phone number. Microsoft Entra allows one. |
| **OtherMails** | String[] | No | Other email addresses. |
| **ManagerId** | String | No | The Microsoft Entra object id of the user's manager. |
| **UserType** | String | No | `Member` (the default when left out) or `Guest`. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. JSON uses Depth 100; piped tenants return one array. |

<details>
<summary>Examples</summary>

```powershell
$password = Read-Host -AsSecureString -Prompt 'Initial password'
New-InforcerUser -TenantId 'Contoso' -DisplayName 'Jo Bloggs' -UserPrincipalName 'jo.bloggs@contoso.com' -Password $password
New-InforcerUser -TenantId 'Contoso' -DisplayName 'Jo Bloggs' -UserPrincipalName 'jo.bloggs@contoso.com' -Password $password -GivenName 'Jo' -Surname 'Bloggs' -Department 'Sales' -UsageLocation 'GB' -AccountEnabled $false
New-InforcerUser -TenantId 'Contoso' -DisplayName 'Jo Bloggs' -UserPrincipalName 'jo.bloggs@contoso.com' -Password $password -WhatIf
New-InforcerUser -TenantId 'Contoso' -DisplayName 'Jo Bloggs' -UserPrincipalName 'jo.bloggs@contoso.com' -Password $password -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
DisplayName       : Jo Bloggs
UserPrincipalName : jo.bloggs@contoso.com
Id                : 00000000-0000-0000-0000-000000000005
TenantId          : 00000000-0000-0000-0000-000000000001
```

</details>

---

## Set-InforcerUser

Updates a Microsoft Entra user's profile, manager or whether they can sign in, resets their password, changes their licences or group memberships, changes their Exchange Online mailbox (shared or user, online archive, address lists, email addresses, automatic replies, forwarding, permissions, calendar sharing, mail groups, inbox rules, mail apps), removes registered sign-in methods or resets MFA, issues a Temporary Access Pass, or signs them out of every session. Needs a login with an API client (`Connect-Inforcer -ClientId -ClientSecret`); with an API key it stops with the error `RequiresApiClient`, because the beta API cannot change users.

Only the parameters you pass are changed; every other field stays as it is. Pass an empty string (`''`) or `$null` to clear a field, such as `-JobTitle ''`, or `-ManagerId ''` to remove the manager. `DisplayName`, `MailNickname`, `UserPrincipalName`, `Mail` and `UserType` cannot be cleared. `-AccountEnabled $false` blocks sign-in, but existing sessions last until their tokens expire. `Get-InforcerUser` can show the old values for a few seconds, until Microsoft Entra has the change everywhere. Returns nothing, except the pass with `-TemporaryAccessPass`. Supports `-WhatIf` and `-Confirm`.

When the manager could not be changed but the other changes were saved (HTTP 502), the error lists each step and whether it was applied, for example `Steps: profile: succeeded; manager: failed (Manager not found)`.

`-Password` sets a new password; the user must change it at the next sign-in unless you pass `-ForceChangePasswordNextSignIn $false`. The password is sent only in the request body and never written to verbose output. `-RevokeSessions` signs the user out of every session; access tokens already issued stay valid until they expire, typically within 90 minutes. `-RemoveAuthenticationMethod` deletes sign-in methods by their `id` from `Get-InforcerUser -IncludeAuthenticationMethods`; only methods with `deletable` true can go, and Microsoft Entra can still refuse one, such as the default method while another phone remains. `-ResetMfa` deletes every deletable method in one request, in the order Microsoft Entra needs, so the user must register MFA again; the password is kept. `-AddLicense`/`-RemoveLicense` change licences by `skuId` in one request; if one is refused, nothing changes. `-AddGroup`/`-RemoveGroup` change Microsoft Entra group memberships; adding runs first and removing only after every add succeeded, so a user moved between groups is never left in neither, and a group the user is already in (or not in) counts as done. `-TemporaryAccessPass` creates a Temporary Access Pass and returns it (shown only once; it replaces an existing pass). Mailbox changes (`-MailboxType`, `-EnableArchive`, `-HiddenFromAddressLists`, `-AddEmailAddress`, `-PrimaryEmailAddress`, `-RemoveEmailAddress`, `-AutoReply`, `-ForwardTo`/`-RemoveForwarding`, `-GrantMailboxPermission`/`-RemoveMailboxPermission`, `-GrantCalendarAccess`/`-RemoveCalendarAccess`, `-AddMailGroup`/`-RemoveMailGroup`, `-RemoveInboxRule`/`-RemoveAllInboxRules`, `-AllowMailApp`/`-BlockMailApp`) are queued in Exchange Online, which applies one change to a mailbox at a time, about a minute each; the cmdlet waits for each with a progress bar until it has succeeded or failed (at most 5 minutes; a change still queued then is the error `MailboxActionTimedOut` with its action id, and the steps after it do not run, so a licence is never removed before the mailbox is shared) before the next step. Outlook's address book can take up to 48 hours to show a hidden mailbox. One call runs its steps in this order: profile update, licences (when `-AddLicense` is given), adding to groups, removing from groups, mailbox type, online archive, address lists, adding email addresses, primary address, removing email addresses, automatic replies, forwarding, mailbox permissions (grant, then remove), calendar sharing (share, then unshare), mail groups (add, then remove), inbox rules, mail apps (one change for all), licences (when only `-RemoveLicense` is given, so a mailbox is converted to shared before its licence goes), password reset, removing sign-in methods (one request each), MFA reset, sign-out, Temporary Access Pass (last, so a failed step never hides the pass). When a step fails, the later steps are skipped and the error `UserUpdatePartlyApplied` says which steps were already done and which were not.

**Pipeline:** users from `Get-InforcerUser` or `New-InforcerUser` can be piped in; `-UserId` binds from their `id` and `-TenantId` from their `TenantId` when they have one.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: none (not available on the beta API).
**Required API scope(s) (API key, beta)**: not available with an API key.
**Endpoints on v1**: `PATCH /v1/tenants/{msTenantId}/users/{userId}` (profile fields), `POST /v1/tenants/{msTenantId}/users/{userId}/assignLicenses` (`-AddLicense`/`-RemoveLicense`), `POST /v1/tenants/{msTenantId}/users/{userId}/groups` (`-AddGroup`, then `-RemoveGroup`), `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/type` (`-MailboxType`), `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/archive` (`-EnableArchive`), `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/addressListVisibility` (`-HiddenFromAddressLists`), `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/emailAddresses` (`-AddEmailAddress`, `-PrimaryEmailAddress`), `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/emailAddresses/{address}` (`-RemoveEmailAddress`), `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/autoReply` (`-AutoReply`), `PATCH`/`DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/forwarding` (`-ForwardTo`/`-RemoveForwarding`), `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/permissions` and `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/permissions/{permission}/{trusteeId}` (`-GrantMailboxPermission`/`-RemoveMailboxPermission`), `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/calendarAccess` and `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/calendarAccess/{trusteeId}` (`-GrantCalendarAccess`/`-RemoveCalendarAccess`), `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/mailGroups` and `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/mailGroups/{groupId}` (`-AddMailGroup`/`-RemoveMailGroup`), `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/inboxRules/{ruleId}` and `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/inboxRules?all=true` (`-RemoveInboxRule`/`-RemoveAllInboxRules`), `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/mailApps` (`-AllowMailApp`/`-BlockMailApp`), each followed by `GET /v1/tenants/{msTenantId}/users/{userId}/mailbox/actions/{actionId}` until done, `POST /v1/tenants/{msTenantId}/users/{userId}/password` (`-Password`), `DELETE /v1/tenants/{msTenantId}/users/{userId}/authenticationMethods/{methodId}` (`-RemoveAuthenticationMethod`), `DELETE /v1/tenants/{msTenantId}/users/{userId}/mfa` (`-ResetMfa`), `POST /v1/tenants/{msTenantId}/users/{userId}/authenticationMethods/temporaryAccessPasses` (`-TemporaryAccessPass`), `POST /v1/tenants/{msTenantId}/users/{userId}/revokeSessions` (`-RevokeSessions`) (+ `GET /v1/tenants` for a tenant name)
**Required API client permission(s) (v1)**: User & Group Management (write) + Tenants (only for a tenant name) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Request schemas**: [UserUpdate](./API-REFERENCE.md#userupdate) | [PasswordReset](./API-REFERENCE.md#passwordreset) | [UserLicenseAssignment](./API-REFERENCE.md#userlicenseassignment) | [UserGroupsChange](./API-REFERENCE.md#usergroupschange)
**Polled schema** (after every mailbox change): [MailboxAction](./API-REFERENCE.md#mailboxaction)
**Output schema** (with `-TemporaryAccessPass`): [TemporaryAccessPass](./API-REFERENCE.md#temporaryaccesspass)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **TenantId** | Object | Yes | Microsoft tenant ID (GUID) or tenant name. Aliases: `ClientTenantId`, `MsTenantId`. Supports pipeline input by property name. |
| **UserId** | String | Yes | The user's Microsoft Entra object id. Alias: `Id`. Supports pipeline input by property name. |
| **AccountEnabled** | Bool | No | Whether the user can sign in. |
| **DisplayName**, **MailNickname**, **UserPrincipalName**, **Mail** | String | No | Cannot be cleared; an empty value is refused. |
| **GivenName**, **Surname**, **JobTitle**, **Department**, **OfficeLocation**, **StreetAddress**, **City**, **State**, **PostalCode**, **Country**, **MobilePhone**, **UsageLocation**, **PreferredLanguage**, **CompanyName**, **EmployeeId**, **EmployeeType** | String | No | Profile fields; `''` clears the field. Most profile changes are refused for a user synced from on-premises Active Directory: change them there. |
| **BusinessPhones**, **OtherMails** | String[] | No | Replace the whole list; `@()` clears it. Microsoft Entra allows one business phone. |
| **ManagerId** | String | No | The manager's Microsoft Entra object id; `''` removes the manager. |
| **UserType** | String | No | `Member` or `Guest`. Cannot be cleared. |
| **AddLicense** | Guid[] | No | `skuId`s of licences to give the user (from `Get-InforcerTenant -IncludeSubscriptions`, which also shows free seats, or `assignedLicenses` of `Get-InforcerUser -UserId`). The user needs a usage location. |
| **RemoveLicense** | Guid[] | No | `skuId`s of licences to take from the user. A licence given through a group is refused. |
| **AddGroup** | Guid[] | No | Object ids of Microsoft Entra groups (at most 20) to add the user to. Role-assignable groups, dynamic groups, distribution lists and mail-enabled security groups are refused. |
| **RemoveGroup** | Guid[] | No | Object ids of Microsoft Entra groups (at most 20) to remove the user from; runs only after `-AddGroup` succeeded. Role-assignable groups, dynamic groups, distribution lists and mail-enabled security groups are refused. |
| **HiddenFromAddressLists** | Bool | No | `$true` hides the mailbox from the address lists, `$false` shows it again. Waits until Exchange Online has applied it (at most 5 minutes). A Global Administrator's mailbox is refused. |
| **MailboxType** | String | No | `User` or `Shared`. Converts the mailbox, for a leaver before the licence is removed. `User` needs a licence with Exchange Online (`-AddLicense` in the same call runs first); without one the step fails with `MailboxLicenseMissing` and nothing changes. A new licence can take a few minutes to reach Exchange. |
| **EnableArchive** | Switch | No | Turns on the online archive. It cannot be turned off here; mail moves into it under the tenant's retention policy. Refused for a user synced from on-premises. |
| **AutoReply** | Object | No | Hashtable, or the `autoReply` from `Get-InforcerUser -IncludeMailbox` (nulls and `simplified` are left out): `status` (`disabled`, `alwaysEnabled`, `scheduled`), `internalReplyMessage`, `externalAudience` (`none`, `contactsOnly`, `all`), `externalReplyMessage`, `scheduledStartDateTime`, `scheduledEndDateTime`. Exchange sets the replies as a whole; with `disabled` only `status` is sent. |
| **ForwardTo** | String | No | A user's object id in the tenant, or an address on a verified domain. Replaces earlier forwarding. |
| **KeepForwardedCopy** | Switch | No | Keeps a copy of forwarded mail. Only with `-ForwardTo` (else `ForwardToRequired`). |
| **RemoveForwarding** | Switch | No | Stops forwarding. Not with `-ForwardTo` (`ConflictingForwarding`). |
| **GrantMailboxPermission** | Object[] | No | Each `@{ permission = 'fullAccess'\|'sendAs'\|'sendOnBehalf'; trusteeId = '<user id>'; automapping = $true }` (`automapping` only for `fullAccess`). Missing keys stop with `InvalidMailboxPermission`. |
| **RemoveMailboxPermission** | Object[] | No | Each with `permission` and `trusteeId`, such as entries of `mailbox.permissions`. Inherited ones cannot be removed. |
| **GrantCalendarAccess** | Object[] | No | Each `@{ trusteeId = '<user id>'; role = 'reviewer'\|'editor'\|'delegate' }`: share the calendar with a member of the tenant (not a guest), or change their role. A missing id or other role stops with `InvalidCalendarAccess`. |
| **RemoveCalendarAccess** | Guid[] | No | Object ids of users whose calendar access is taken away, whatever their role (`trusteeId` of `mailbox.calendarAccess`). |
| **AddMailGroup**, **RemoveMailGroup** | Guid[] | No | Object ids of distribution lists or mail-enabled security groups. Microsoft 365 groups and on-premises groups are refused. |
| **AddEmailAddress** | String[] | No | Addresses to add, on domains verified in the tenant. |
| **PrimaryEmailAddress** | String | No | Adds the address if needed and makes it the main one, before `-RemoveEmailAddress` runs. |
| **RemoveEmailAddress** | String[] | No | Addresses to remove; the main and sign-in address are refused. |
| **RemoveInboxRule** | String[] | No | Ids from `mailbox.inboxRules`; rules with `deletable` false fail. |
| **RemoveAllInboxRules** | Switch | No | Removes every rule Exchange can remove (the junk filter and similar stay). |
| **AllowMailApp**, **BlockMailApp** | String[] | No | Mail apps to allow or block: `OutlookWeb` (also the new Outlook for Windows), `OutlookDesktop` (classic Outlook for Windows), `OutlookMac`, `ExchangeWebServices`, `Imap`, `Pop`, `OutlookApp` (iOS and Android), `OtherMailApps` (Exchange ActiveSync). Sent as one change; apps not named keep their setting. A tenant-wide policy can still block an allowed app. The same app in both stops with `ConflictingMailApp`. |
| **Password** | SecureString | No | A new password. It must meet the tenant's password policy. Refused for a user synced from on-premises Active Directory, and for a user Microsoft Entra does not let inforcer change (usually one with an admin role). |
| **ForceChangePasswordNextSignIn** | Bool | No | Whether the user must change the new password at the next sign-in. Default: `$true`. Only with `-Password`; on its own it stops with `PasswordRequired`. |
| **RemoveAuthenticationMethod** | String[] | No | Ids of registered sign-in methods to delete, from `authenticationMethods` of `Get-InforcerUser -IncludeAuthenticationMethods`. Only methods with `deletable` true. |
| **ResetMfa** | Switch | No | Deletes every deletable sign-in method, so the user must register MFA again. The password is kept. |
| **TemporaryAccessPass** | Switch | No | Creates a Temporary Access Pass and returns it. Runs after `-ResetMfa`. |
| **TemporaryAccessPassLifetime** | Int | No | Minutes, 10 to 43200 (and within the tenant's policy). Only with `-TemporaryAccessPass`. |
| **TemporaryAccessPassUsableOnce** | Bool | No | Whether the pass works only once. Only with `-TemporaryAccessPass`. |
| **RevokeSessions** | Switch | No | Signs the user out of every session. |

At least one field, `-AddLicense`, `-RemoveLicense`, a mailbox change, `-Password`, `-RemoveAuthenticationMethod`, `-ResetMfa`, `-TemporaryAccessPass` or `-RevokeSessions` must be passed; otherwise the cmdlet stops with `NoChangeSpecified` without a request.

<details>
<summary>Examples</summary>

```powershell
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -Department 'Sales' -JobTitle 'Account Manager'
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -AccountEnabled $false -RevokeSessions
$password = Read-Host -AsSecureString -Prompt 'New password'
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -Password $password -RevokeSessions
# Lock out a compromised account: new password, every removable sign-in method deleted, signed out everywhere
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -Password $password -ResetMfa -RevokeSessions
# New sign-in methods after an MFA reset: one-time pass, valid for an hour
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -ResetMfa -TemporaryAccessPass -TemporaryAccessPassLifetime 60 -TemporaryAccessPassUsableOnce $true
# Licence: set the usage location, then give the licence
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -UsageLocation 'GB' -AddLicense '00000000-0000-0000-0000-0000000000b1'
# Offboard a leaver: block sign-in, hide the mailbox from the address book, end every session
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -AccountEnabled $false -HiddenFromAddressLists $true -RevokeSessions
# Offboard and keep the mail: shared mailbox, automatic reply, manager gets full access, then the licence goes
$reply = @{ status = 'alwaysEnabled'; externalAudience = 'all'; internalReplyMessage = 'Jo has left Contoso. Please contact sales@contoso.com.'; externalReplyMessage = 'Jo has left Contoso. Please contact sales@contoso.com.' }
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -AccountEnabled $false -MailboxType Shared -AutoReply $reply -GrantMailboxPermission @{ permission = 'fullAccess'; trusteeId = '00000000-0000-0000-0000-000000000006' } -RemoveLicense '00000000-0000-0000-0000-0000000000b1' -RevokeSessions
# Compromised mailbox: stop forwarding and remove the inbox rules that send mail outside the tenant
$mailbox = (Get-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -IncludeMailbox).mailbox
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -RemoveForwarding -RemoveInboxRule @($mailbox.inboxRules | Where-Object forwardsExternally).id
# Block IMAP and POP and make a colleague a delegate of the calendar
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -BlockMailApp Imap, Pop -GrantCalendarAccess @{ trusteeId = '00000000-0000-0000-0000-000000000006'; role = 'delegate' }
# Move the user to another group: added to the new one first, then removed from the old one
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -AddGroup '00000000-0000-0000-0000-0000000000c2' -RemoveGroup '00000000-0000-0000-0000-0000000000c1'
# New main address, old one removed in the same call
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -PrimaryEmailAddress 'jo.bloggs@contoso.com' -RemoveEmailAddress 'jo@contoso.com'
# Remove one lost phone, keep the other sign-in methods
$user = Get-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -IncludeAuthenticationMethods
Set-InforcerUser -TenantId 'Contoso' -UserId $user.id -RemoveAuthenticationMethod @($user.authenticationMethods | Where-Object phoneNumber -eq '+44 7700 900000').id
Get-InforcerUser -TenantId 'Contoso' -Search 'Adele' | Set-InforcerUser -TenantId 'Contoso' -ManagerId ''
Set-InforcerUser -TenantId 'Contoso' -UserId '00000000-0000-0000-0000-000000000005' -UsageLocation 'GB' -WhatIf
```

</details>

<details>
<summary>Example output</summary>

With `-TemporaryAccessPass`:

```
id                  : 00000000-0000-0000-0000-0000000000c1
temporaryAccessPass : Ab3#kq7P
startDateTime       : 2026-11-15T10:00:00+00:00
lifetimeInMinutes   : 60
usableOnce          : True
userId              : 00000000-0000-0000-0000-000000000005
```

Otherwise none. With `-WhatIf`:

```
What if: Performing the operation "update usageLocation" on target "user 00000000-0000-0000-0000-000000000005 in tenant 00000000-0000-0000-0000-000000000001".
```

</details>

---

## Get-InforcerGroup

Retrieves Entra ID groups from an inforcer tenant. When called without `-Group`, returns all groups (GroupSummary objects) with optional search filtering and auto-pagination. When called with `-Group`, resolves the group by GUID or display name and returns the full group detail (Group object) including members (on v1 the members come from a separate paged call, so a very large group takes one call per page of members).

**Pipeline:** piped tenants (for example `Get-InforcerTenant | Get-InforcerGroup`) are handled one by one; each result gets a `TenantId` property naming its tenant, and `-OutputType JsonObject` returns one JSON array for all of them. Calls without pipeline input are unchanged.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/tenants/{tenantId}/groups` (list) or `GET /beta/tenants/{tenantId}/groups/{groupId}` (detail) — plus `GET /beta/tenants` when `-TenantId` is a GUID or name (resolution).
**Required API scope(s) (API key, beta)**: `Tenants.Groups.Read` + `Tenants.Read` *(the `Tenants.Read` part can be skipped if `-TenantId` is always passed as a numeric Client Tenant ID — no lookup needed)*
**Endpoints on v1**: `GET /v1/tenants/{msTenantId}/groups[/{groupId}]`, `.../groups/{groupId}/members` (with `-Group`)
**Required API client permission(s) (v1)**: User & Group Management + Tenants (only for a tenant name) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|--------------|
| **TenantId** | Object | Yes | Tenant (Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only). Aliases: `ClientTenantId`, `MsTenantId`. |
| **Group** | String | Yes* | Group GUID or display name for full detail. Alias: `GroupId`. Resolves name automatically via search. |
| **Search** | String | No | Server-side search filter (List parameter set only). |
| **Filter** | String | No | Client-side wildcard filter applied after retrieving groups. Supports `*` wildcards (e.g., `SG - Entra*`). Requires fetching all groups before filtering (List parameter set only). |
| **MaxResults** | Int | No | Maximum groups to return. `0` = no limit (List parameter set only). |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. |

<details>
<summary>Examples</summary>

```powershell
# List all groups in a tenant
Get-InforcerGroup -TenantId 'Contoso'

# Search for groups
Get-InforcerGroup -TenantId 'Contoso' -Search "Finance"

# Get full detail by display name (resolves automatically)
Get-InforcerGroup -TenantId 'Contoso' -Group "Tailspin Toys"

# Get full detail by GUID
Get-InforcerGroup -TenantId 'Contoso' -Group "00000000-0000-0000-0000-000000000006"

# Pipeline from Get-InforcerTenant
Get-InforcerTenant -TenantId 'Contoso' | Get-InforcerGroup

# JSON output
Get-InforcerGroup -TenantId 'Contoso' -OutputType JsonObject
```

</details>

<details>
<summary>Example output (List)</summary>

```
DisplayName : All Company
Id          : 00000000-0000-0000-0000-000000000006
Description : This is the default group for everyone in the network
Mail        : allcompany@contoso.onmicrosoft.com
Visibility  : Public
GroupTypes  : Unified
```

> **`MembershipRule` is filled on the list.** Since inforcer fixed this (2026-11, verified live 2026-11-03),
> the list returns the rule for every `DynamicMembership` group on both APIs, and the list view shows it.

</details>

<details>
<summary>Example output (ById)</summary>

```
DisplayName           : SG - Contoso - All Internal Users
Id                    : 00000000-0000-0000-0000-000000000007
Description           : This group contains all users in the organization.
Mail                  :
Visibility            :
GroupTypes            : DynamicMembership
MembershipRule        : (user.userType -eq "Member")
MailEnabled           : False
CreatedDateTime       : 2026-02-18T21:22:23+00:00
OnPremisesSyncEnabled : False (cloud-only)
Members               : (none)
```

`MembershipRule` appears only when the group has one — static groups render exactly as before, with no
blank row.

`OnPremisesSyncEnabled` is always shown, and distinguishes the API's three states rather than printing
a bare `True`/blank:

| API value | Rendered | Meaning |
|-----------|----------|---------|
| `true` | `True` | Synced from on-premises AD |
| `null` | `False (cloud-only)` | Never synced — created in the cloud |
| `false` | `False (no longer syncing)` | Was synced from on-premises AD, no longer is |

Both properties are on the object in raw API form (`membershipRule`, `onPremisesSyncEnabled`) and are
unaffected by the display formatting — `-OutputType JsonObject` and `Select-Object` see the raw values.

</details>

---

## Set-InforcerGroup

Adds users to a Microsoft Entra group and removes others from it, in one request. Needs a login with an API client (`Connect-Inforcer -ClientId -ClientSecret`); with an API key it stops with the error `RequiresApiClient`, because the beta API cannot change groups. Each user is changed on its own, so a user who cannot be added does not stop the removals, and a user already in the group (or not in it) counts as done, so the same command can safely run again. When some users changed and others did not, the error lists each user (`Steps: ...`). Role-assignable groups, dynamic groups, distribution lists and mail-enabled security groups cannot be changed this way. Returns nothing. Supports `-WhatIf` and `-Confirm`. To change the groups of one user, use `Set-InforcerUser -AddGroup`/`-RemoveGroup`.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: none (not available on the beta API).
**Required API scope(s) (API key, beta)**: not available with an API key.
**Endpoints on v1**: `POST /v1/tenants/{msTenantId}/groups/{groupId}/members` (+ `GET /v1/tenants/{msTenantId}/groups` for a group name, `GET /v1/tenants` for a tenant name)
**Required API client permission(s) (v1)**: User & Group Management (write) + Tenants (only for a tenant name) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Request schema**: [GroupMembersChange](./API-REFERENCE.md#groupmemberschange)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **TenantId** | Object | Yes | Microsoft tenant ID (GUID) or tenant name. Aliases: `ClientTenantId`, `MsTenantId`. Supports pipeline input by property name. |
| **Group** | String | Yes | The group's object ID or display name. Alias: `GroupId`. |
| **AddMember** | Guid[] | No | Object IDs of the users to add, at most 20. |
| **RemoveMember** | Guid[] | No | Object IDs of the users to remove, at most 20. A user in both lists stops with `ConflictingMember`; neither list stops with `NoChangeSpecified`. |

<details>
<summary>Examples</summary>

```powershell
Set-InforcerGroup -TenantId 'Contoso' -Group 'Sales' -AddMember '00000000-0000-0000-0000-000000000005', '00000000-0000-0000-0000-000000000006'
Set-InforcerGroup -TenantId 'Contoso' -Group '00000000-0000-0000-0000-0000000000c1' -AddMember '00000000-0000-0000-0000-000000000005' -RemoveMember '00000000-0000-0000-0000-000000000006' -WhatIf
```

No output on success.

</details>

---

## Get-InforcerRole

Retrieves Entra ID directory role definitions from an inforcer tenant. Returns role definitions including display name, description, and whether the role is built-in, enabled, or privileged.

**Pipeline:** piped tenants (for example `Get-InforcerTenant | Get-InforcerRole`) are handled one by one; each result gets a `TenantId` property naming its tenant, and `-OutputType JsonObject` returns one JSON array for all of them. Calls without pipeline input are unchanged. With client credentials `-OutputType JsonObject` is always a JSON array (`[]` for no roles); with an API key one role is a bare JSON object, as in 0.8.0.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/tenants/{tenantId}/roles` — plus `GET /beta/tenants` when `-TenantId` is a GUID or name (resolution).
**Required API scope(s) (API key, beta)**: `Tenants.Roles.Read` + `Tenants.Read` *(the `Tenants.Read` part can be skipped if `-TenantId` is always passed as a numeric Client Tenant ID — no lookup needed)*
**Endpoints on v1**: `GET /v1/tenants/{msTenantId}/directoryRoles`
**Required API client permission(s) (v1)**: Entra Dashboard + Tenants (only for a tenant name) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|--------------|
| **TenantId** | Object | Yes | Tenant (Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only). Aliases: `ClientTenantId`, `MsTenantId`. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. |

<details>
<summary>Examples</summary>

```powershell
# List all roles in a tenant
Get-InforcerRole -TenantId 'Contoso'

# Filter to privileged roles only
Get-InforcerRole -TenantId 'Contoso' | Where-Object IsPrivileged -eq $true

# Pipeline from Get-InforcerTenant
Get-InforcerTenant -TenantId 'Contoso' | Get-InforcerRole

# JSON output
Get-InforcerRole -TenantId 'Contoso' -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
DisplayName  : Global Administrator
Id           : 00000000-0000-0000-0000-000000000008
Description  : Can manage all aspects of Microsoft Entra ID and Microsoft services that use Microsoft Entra identities.
IsBuiltIn    : True
IsEnabled    : True
IsPrivileged : True
```

</details>

---

## Get-InforcerSecureScore

Retrieves the current and historic Microsoft Secure Score for a tenant, including up to 90 days of daily score history, per-category breakdown, and actionable control profiles with remediation guidance.

**Pipeline:** piped tenants (for example `Get-InforcerTenant | Get-InforcerSecureScore`) are handled one by one; each result gets a `TenantId` property naming its tenant, and `-OutputType JsonObject` returns one JSON array for all of them. Calls without pipeline input are unchanged. Without pipeline input `-OutputType JsonObject` is one JSON object.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/tenants/{tenantId}/secureScores` — plus `GET /beta/tenants` when `-TenantId` is a GUID or name (resolution).
**Required API scope(s) (API key, beta)**: `Tenants.SecureScores.Read` + `Tenants.Read` *(the `Tenants.Read` part can be skipped if `-TenantId` is always passed as a numeric Client Tenant ID — no lookup needed)*
**Endpoints on v1**: `GET /v1/tenants/{msTenantId}/secureScores`
**Required API client permission(s) (v1)**: Entra Dashboard + Tenants (only for a tenant name) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Output schema**: [TenantSecureScore](./API-REFERENCE.md#tenantsecurescoredetails) — includes `Scores` (90-day history), `ControlProfiles` (actionable recommendations), and `ControlCategoryScores`.

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|--------------|
| **TenantId** | Object | Yes | Tenant (Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only). Aliases: `ClientTenantId`, `MsTenantId`. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. |

<details>
<summary>Examples</summary>

```powershell
# Summary view for one tenant
$s = Get-InforcerSecureScore -TenantId 'Contoso'
$s

# Full recommendation list, biggest wins first
$s.ControlProfiles | Sort-Object ScoreDifference -Descending

# Top 10 quick wins as a compact table
$s.ControlProfiles | Sort-Object ScoreDifference -Descending | Select-Object -First 10 |
    Format-Table Title, ControlCategory, Service, ScoreDifference -AutoSize

# One specific recommendation with full detail (including HTML remediation)
$s.ControlProfiles | Where-Object Id -eq 'AdminMFAV2' | Select-Object *

# Unfinished work grouped by category with total potential gain
$s.ControlProfiles | Where-Object ScoreDifference -gt 0 |
    Group-Object ControlCategory |
    Select-Object Name, Count, @{n='TotalGain';e={($_.Group | Measure-Object ScoreDifference -Sum).Sum}}

# Score trend for the last 30 days
$s.Scores | Select-Object -First 30 CreatedDateTime, CurrentScore, CurrentScorePercentage

# Category history — Identity's daily scores
($s.ControlCategoryScores | Where-Object ControlCategory -eq 'Identity').HistoricScores |
    Format-Table CreatedDateTime, CurrentScore, MaxScore, CurrentScorePercentage -AutoSize

# Export the recommendations to CSV for a ticket
$s.ControlProfiles | Sort-Object ScoreDifference -Descending |
    Select-Object Title, ControlCategory, Service, CurrentScore, MaxScore, ScoreDifference, ActionUrl |
    Export-Csv ./secure-score-actions.csv -NoTypeInformation

# Open the fix page for the top recommendation
Start-Process ($s.ControlProfiles | Sort-Object ScoreDifference -Descending | Select-Object -First 1).ActionUrl

# Pipeline from Get-InforcerTenant
Get-InforcerTenant -TenantId 'Contoso' | Get-InforcerSecureScore

# JSON output
Get-InforcerSecureScore -TenantId 'Contoso' -OutputType JsonObject
```

</details>

<details>
<summary>Example output (default list view)</summary>

```
CurrentScore           : 1002.88
MaxScore               : 1267
CurrentScorePercentage : 79.15
LicensedUserCount      : 0
EnabledServices        : HasAADP1, HasCASD, HasMDOP1, HasDLP, HasAIPP1, HasMDB, HasSPOP1
ScoreHistory           : 90 day(s), 2026-04-09 → 2026-07-07 (latest 1002.88 / 1267)
ControlCategoryScores  : Identity: 49.13/71, Apps: 177/198, Data: 7/9, Device: 769.75/989
ControlProfilesCount   : 64
TopRecommendations     : +10 Ensure multifactor authentication is enabled for all users in administrative roles
                         +8.75 Fix Microsoft Defender for Endpoint sensor data collection in macOS
                         +8.75 Fix Microsoft Defender for Endpoint impaired communications in macOS
Hint                   : Use $obj.ControlProfiles | Sort-Object ScoreDifference -Descending for the full list. .Scores / .ControlCategoryScores[0].HistoricScores for the history.
```

Each nested item in `.ControlProfiles` carries the PSTypeName `InforcerCommunity.SecureScoreControlProfile` and renders as a compact list (`Title`, `ControlCategory`, `Service`, current/max score with potential gain, `RemediationImpact`, `ActionUrl`, `Id`) — the full HTML `remediation` string is still on the object as `.remediation` when needed.

Use `| Select-Object *` to see all properties on any level.

</details>

---

## Get-InforcerTdrThreat

Retrieves the threats inforcer's threat detection and response (TDR) raised: incidents built from a user's indicators. Without `-ThreatId` it searches the threats open at any time in the date range, newest first, across the tenants you pass or every tenant the API client may view; without `-DateFrom`/`-DateTo` inforcer searches the last 7 days. Piped tenants are searched in one request. Threats spawned from another threat are not listed; read them with `-ThreatId`. With `-ThreatId` it returns one threat plus its AI-written `summary` (Markdown) and `iocs`, each with the `indicatorId` for `Get-InforcerTdrIndicator -IndicatorId`. Needs a login with an API client; with an API key it stops with `RequiresApiClient`. A tenant needs a TDR licence.

TDR data exists only for tenants with a TDR or TDR Trial licence; a TDR Prospecting tenant is not available through the API, so it is never returned.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: none (not available on the beta API).
**Required API scope(s) (API key, beta)**: not available with an API key.
**Endpoints on v1**: `POST /v1/tdr/threats/search` (every page) or `GET /v1/tdr/threats/{threatId}` (+ `GET /v1/tenants` for a tenant name)
**Required API client permission(s) (v1)**: Threats, view incidents (`tdr:incidents:view`, named in the spec) + Tenants (only for a tenant name)

**Response schema**: [TdrThreat](./API-REFERENCE.md#tdrthreat)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **Format** | String | No | `Raw` (default). |
| **TenantId** | Object | No | Only threats in these tenants: Microsoft tenant ID (GUID) or tenant name. Leave it out to search every tenant; a `-TenantId` with only empty values is refused (`InvalidTenantId`), an empty value next to others is skipped, and an empty pipeline returns nothing. Aliases: `ClientTenantId`, `MsTenantId`. Supports pipeline input by property name. |
| **ThreatId** | Guid | Yes (ById) | Return this threat, with its summary and IoCs. |
| **Status** | String[] | No | `open`, `triaging`, `remediating`, `pendingReview`, `closed`. |
| **Severity** | String[] | No | `info`, `medium`, `high`, `critical`. |
| **Verdict** | String[] | No | Closed threats only: `remediated`, `falsePositive`, `acceptedRisk`, `merged`, `benign` (Microsoft classified every alert on the threat benign). |
| **DateFrom** | DateTime | No | Threats still open at or after this time. Default: 7 days before `-DateTo`. |
| **DateTo** | DateTime | No | Threats opened at or before this time. Default: now. |
| **MaxResults** | Int | No | Stop after this many threats. `0` = no limit (default). |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject` (a JSON array; one object with `-ThreatId`; Depth 100). |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerTdrThreat -Status open, triaging, remediating -Severity high, critical
Get-InforcerTdrThreat -TenantId 'Contoso' -DateFrom (Get-Date).AddDays(-30)
(Get-InforcerTdrThreat -ThreatId '00000000-0000-0000-0000-0000000000d1').summary
Get-InforcerTdrThreat -Severity critical -OutputType JsonObject | Set-Content threats.json
```

</details>

<details>
<summary>Example output</summary>

```
UserDisplayName   : Jo Bloggs
UserPrincipalName : jo.bloggs@contoso.com
Severity          : high
Status            : remediating
Classification    : potentialCompromise
OpenedAt          : 18/11/2026 09:14:03
SubjectDeviceName : CONTOSO-LT-042
DevicesAffected   : 1
Simulated         : False
Id                : 00000000-0000-0000-0000-0000000000d1
MsTenantId        : 00000000-0000-0000-0000-000000000001
```

`Verdict`, `ClosedAt`, `SubjectDeviceName` and `Summary` show only when set. `linkedDevices` and `iocs` stay on the object (`| Select-Object *`).

</details>

---

## Get-InforcerTdrIndicator

Retrieves the indicators (single detections, such as a sign-in through Tor) inforcer's threat detection and response raised. Without `-IndicatorId` it searches the indicators whose event happened in the date range, newest first, each in its latest version within the range, across the tenants you pass or every tenant the API client may view. inforcer searches at most 30 days at a time, so the cmdlet searches a longer range in 30-day steps, newest first (one search per 30 days, an indicator on a step's edge listed once); without `-DateFrom` it searches the last 30 days. `-ThreatId` limits the search to the indicators behind one threat (inforcer refuses a threat with more than 2000 in one step; narrow it with `-AlertType`). With `-IndicatorId` it returns one indicator; the id is opaque, pass it as a search or a threat's `iocs` gave it. Needs a login with an API client; with an API key it stops with `RequiresApiClient`.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: none (not available on the beta API).
**Required API scope(s) (API key, beta)**: not available with an API key.
**Endpoints on v1**: `POST /v1/tdr/indicators/search` (every page) or `GET /v1/tdr/indicators/{indicatorId}` (+ `GET /v1/tenants` for a tenant name)
**Required API client permission(s) (v1)**: Threats, view indicators (`tdr:indicators:view`, named in the spec) + Tenants (only for a tenant name)

**Response schema**: [TdrIndicator](./API-REFERENCE.md#tdrindicator)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **Format** | String | No | `Raw` (default). |
| **TenantId** | Object | No | Only indicators in these tenants: Microsoft tenant ID (GUID) or tenant name. Leave it out to search every tenant; a `-TenantId` with only empty values is refused (`InvalidTenantId`), an empty value next to others is skipped, and an empty pipeline returns nothing. Aliases: `ClientTenantId`, `MsTenantId`. Supports pipeline input by property name. |
| **IndicatorId** | String | Yes (ById) | Return this indicator (opaque id, up to 4096 characters). |
| **ThreatId** | Guid | No | Only the indicators behind this threat. |
| **Severity** | String[] | No | `info`, `medium`, `high`, `critical`. |
| **AlertType** | String[] | No | Alert types, such as `TorExitNode`. |
| **DateFrom** | DateTime | No | Events at or after this time. Default: 30 days before `-DateTo`. A longer range costs one search per 30 days. |
| **DateTo** | DateTime | No | Events at or before this time. Default: now. |
| **MaxResults** | Int | No | Stop after this many indicators. `0` = no limit (default). |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject` (a JSON array; one object with `-IndicatorId`; Depth 100). |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerTdrIndicator -Severity high, critical
Get-InforcerTdrIndicator -ThreatId '00000000-0000-0000-0000-0000000000d1' -DateFrom (Get-Date).AddDays(-90)
(Get-InforcerTdrThreat -ThreatId '00000000-0000-0000-0000-0000000000d1').iocs | Where-Object indicatorId | ForEach-Object { Get-InforcerTdrIndicator -IndicatorId $_.indicatorId }
Get-InforcerTdrIndicator -AlertType TorExitNode -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
AlertType         : TorExitNode
Severity          : high
MitreStage        : initialAccess
EventTime         : 18/11/2026 09:11:58
DetectedAt        : 18/11/2026 09:12:40
UserPrincipalName : jo.bloggs@contoso.com
Description       : Activity on this account came through Tor, a network that deliberately hides where a person really is.
Id                : Q29udG9zb3xUb3JFeGl0Tm9kZXwwMDAx
MsTenantId        : 00000000-0000-0000-0000-000000000001
```

</details>

---

## Get-InforcerTdrLog

Searches the raw log events inforcer's threat detection and response collected from one tenant, newest first: Microsoft Entra interactive and non-interactive user sign-ins, service principal sign-ins and directory audits, and Microsoft 365 audit events. Every event carries the fields all logs share, plus one object named after its `logType` with the rest (a `nonInteractiveSignIn` keeps them in `signIn`). Needs a login with an API client (`Connect-Inforcer -ClientId -ClientSecret`); an API-key login stops with `RequiresApiClient`.

inforcer searches at most 24 hours at a time and only the last 30 days. Without `-DateFrom` the cmdlet searches the last 24 hours; a longer range is searched in 24-hour steps, newest first. Every step and every page of 500 events is one search, and inforcer allows 20 searches per 5 minutes and 1000 a day for all your API clients and AI apps (MCP) together. Past that limit the cmdlet waits as long as inforcer asks (at most 5 minutes, three times per search) and carries on, so a long range can take a while: narrow it with `-LogType`, `-UserPrincipalName` or `-MaxResults`. Events are returned as they are found, so `Select-Object -First` stops the search early. A search that fails ends the cmdlet; the events found until then are already returned (as JSON they come as one array at the end, which `-ErrorAction Stop` does not reach).

> **Personal data:** the events hold user names, UPNs, IP addresses, locations and what each user did. See [Personal data](#personal-data).

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: none (not available on the beta API).
**Required API scope(s) (API key, beta)**: not available with an API key.
**Endpoints on v1**: `POST /v1/tdr/logs/search` (once per tenant, per 24 hours of the range and per page of 500 events) (+ `GET /v1/tenants` for a tenant name)
**Required API client permission(s) (v1)**: Threats, view events (`tdr:events:view`, named in the spec) + Tenants (only for a tenant name)

**Response schema**: [TdrLogEvent](./API-REFERENCE.md#tdrlogevent)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **Format** | String | No | `Raw` (default). |
| **TenantId** | Object | Yes | Microsoft tenant ID (GUID) or tenant name. Aliases: `ClientTenantId`, `MsTenantId`. Supports pipeline input by property name; piped tenants are searched one after the other. |
| **LogType** | String | No | `signIn` (interactive user sign-ins), `nonInteractiveSignIn` (sign-ins an app made on the user's behalf), `servicePrincipalSignIn`, `directoryAudit`, `m365Audit`, or `all` (default) for every log together. |
| **UserPrincipalName** | String | No | Only events of this user: the user who signed in, or who acted in an audit event. Matched whole, without regard to case. Not allowed with `-LogType servicePrincipalSignIn` (`UserPrincipalNameNotAllowed`). |
| **IncludeSimulated** | Switch | No | Also return the events a threat simulation wrote, which are not real activity. Each event says whether it is `simulated`. |
| **DateFrom** | DateTime | No | Events at or after this time, at most 30 days ago (`InvalidDateRange` when older). Default: 24 hours before `-DateTo`. A longer range costs at least one search per 24 hours. inforcer refuses a search from 30 days ago or older, so the cmdlet searches from 30 days ago plus 20 minutes at the earliest (a search can be resent after waits on the search limit). |
| **DateTo** | DateTime | No | Events at or before this time. Default: now; a time in the future counts as now. |
| **MaxResults** | Int | No | Stop after this many events. `0` = no limit (default). |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject` (a JSON array; Depth 100). |

<details>
<summary>Examples</summary>

```powershell
# Every log event of the last 24 hours
Get-InforcerTdrLog -TenantId 'Contoso'

# One user's sign-ins of the last week (seven searches)
Get-InforcerTdrLog -TenantId 'Contoso' -LogType signIn -UserPrincipalName 'jo.bloggs@contoso.com' -DateFrom (Get-Date).AddDays(-7)

# The role changes of the last 24 hours
Get-InforcerTdrLog -TenantId 'Contoso' -LogType directoryAudit | Where-Object { $_.directoryAudit.category -eq 'RoleManagement' }

# The 100 newest Microsoft 365 audit events as JSON
Get-InforcerTdrLog -TenantId 'Contoso' -LogType m365Audit -MaxResults 100 -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
EventTime     : 18/11/2026 09:11:58
LogType       : signIn
Actor         : jo.bloggs@contoso.com
Activity      : Sign-in to Office 365 Exchange Online
Result        : failure
ResultDetails : Invalid username or password.
IpAddress     : 203.0.113.24
Country       : DE
City          : Frankfurt am Main
Simulated     : False
Id            : 00000000-0000-0000-0000-0000000000e1
MsTenantId    : 00000000-0000-0000-0000-000000000001
```

`Actor` and `Activity` are only shown, not properties: they come from the object named after the log type (`signIn`, `servicePrincipalSignIn`, `directoryAudit` or `m365Audit`; `signIn` also for a `nonInteractiveSignIn`), which holds the rest of the fields (`| Select-Object *`, or `$_.signIn`). `ResultDetails`, `IpAddress`, `Country` and `City` show only when set. An `Id` is not unique: a sign-in and its Microsoft 365 audit event share one.

</details>

---

## Get-InforcerTdrAutoContainment

Retrieves whether auto-containment is on for a tenant, and the settings that limit what it may do. Auto-containment lets inforcer's threat detection and response act on a tenant by itself, such as blocking a user's sign-in. A tenant where it was never set up returns `configured` and `enabled` `False` and `settings` `$null`. The default view lists the settings one per line; the raw object keeps them under `settings`. One request per tenant; the cmdlet adds `msTenantId` to each result so piped tenants can be told apart. A tenant outside the API client's scope, or without a TDR licence, is an error (404). Needs a login with an API client; with an API key it stops with `RequiresApiClient`.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: none (not available on the beta API).
**Required API scope(s) (API key, beta)**: not available with an API key.
**Endpoints on v1**: `GET /v1/tenants/{msTenantId}/tdr/autoContainment` (+ `GET /v1/tenants` for a tenant name)
**Required API client permission(s) (v1)**: Threats, view auto remediation (`tdr:auto_remediation:view`, named in the spec) + Tenants (only for a tenant name)

**Response schema**: [TdrAutoContainment](./API-REFERENCE.md#tdrautocontainment)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **Format** | String | No | `Raw` (default). |
| **TenantId** | Object | Yes | Microsoft tenant ID (GUID) or tenant name. Aliases: `ClientTenantId`, `MsTenantId`. Supports pipeline input by property name. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject` (Depth 100; one JSON array for piped tenants). |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerTdrAutoContainment -TenantId 'Contoso'
Get-InforcerTenant | Get-InforcerTdrAutoContainment -ErrorAction SilentlyContinue | Where-Object enabled
Get-InforcerTdrAutoContainment -TenantId 'Contoso' -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
MsTenantId           : 00000000-0000-0000-0000-000000000001
Enabled              : True
Configured           : True
SeverityThreshold    : high
AllowedActions       : blockUser, revokeSessions
AllowedDeviceActions :
AllowedTargets       :
DeniedTargets        : breakglass@contoso.com
UpdatedAt            : 20/11/2026 14:03:11
UpdatedBy            : SIEM integration
```

</details>

---

## Set-InforcerTdrAutoContainment

Turns auto-containment on or off for a tenant and changes the settings that limit what it may do. Only the parameters you pass change; the rest is kept. Turning it on lets inforcer act on the tenant by itself, such as blocking a user's sign-in, so the cmdlet asks for confirmation by default (`-Confirm:$false` skips it; `-WhatIf` shows the change without making it). On a tenant where auto-containment was never set up, passing any setting sets it up and it stays off unless you also pass `-Enabled $true`; `-Enabled $true` alone there is refused (409), so it is never turned on with settings nobody chose. Settings left out then take their defaults: severity `critical` and every list empty. Returns the tenant's auto-containment after the change. Needs a login with an API client; with an API key it stops with `RequiresApiClient`.

Needs the **TDR Auto-Remediation: Manage** permission (`tdr:auto_remediation:manage`); inforcer's built-in Engineer role does not include it.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: none (not available on the beta API).
**Required API scope(s) (API key, beta)**: not available with an API key.
**Endpoints on v1**: `PATCH /v1/tenants/{msTenantId}/tdr/autoContainment` (+ `GET /v1/tenants` for a tenant name)
**Required API client permission(s) (v1)**: Threats, manage auto remediation (`tdr:auto_remediation:manage`, named in the spec) + Tenants (only for a tenant name)

**Response schema**: [TdrAutoContainment](./API-REFERENCE.md#tdrautocontainment)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **TenantId** | Object | Yes | Microsoft tenant ID (GUID) or tenant name. Aliases: `ClientTenantId`, `MsTenantId`. Supports pipeline input by property name. |
| **Enabled** | Bool | No | `$true` turns auto-containment on, `$false` turns it off. |
| **SeverityThreshold** | String | No | The lowest threat severity it acts on: `critical` or `high`. |
| **AllowedAction** | String[] | No | Actions it may take on users and apps: `blockUser`, `disableServicePrincipal`, `removeAppCredentials`, `removeMailRule`, `removePhishingEmail`, `removeRole`, `removeSiteAdmin`, `revokeAllSessions`, `revokeConsent` (the names inforcer accepts; another name is a `400`). `@()` allows all. At most 50. |
| **AllowedDeviceAction** | String[] | No | Actions it may take on devices: `isolateDevice`, `quarantineFile`, `fullScanClean`. `@()` allows none. |
| **AllowedTarget** | String[] | No | Accounts it may act on: user principal name, object id or app id; a trailing `*` matches every value that starts with the rest. `@()` allows any account. At most 50. |
| **DeniedTarget** | String[] | No | Accounts it must never act on, written as `-AllowedTarget`; these win over `-AllowedTarget`. At most 50. An empty list is `@()`; `$null` (for example an unset variable) is refused for every list, so it cannot clear one by accident. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject` (Depth 100; one JSON array for piped tenants). |

<details>
<summary>Examples</summary>

```powershell
Set-InforcerTdrAutoContainment -TenantId 'Contoso' -SeverityThreshold critical -AllowedAction blockUser -DeniedTarget 'breakglass@contoso.com'
Set-InforcerTdrAutoContainment -TenantId 'Contoso' -Enabled $true
Set-InforcerTdrAutoContainment -TenantId 'Contoso' -Enabled $false -Confirm:$false
Set-InforcerTdrAutoContainment -TenantId 'Contoso' -AllowedDeviceAction isolateDevice -OutputType JsonObject
```

</details>

---

## Export-InforcerTenantDocumentation

Generates comprehensive, human-readable documentation of an entire M365 tenant's configuration as managed through the inforcer API. Collects the tenant, its baselines and its policies, resolves Intune Settings Catalog settingDefinitionIDs to friendly names, and outputs in multiple formats.

The "Profile type" column comes from the policy's type name. The legacy API no longer sends that name, so with an API key the module fills it from the policy type id; a type id it does not know stays blank. Entra, SharePoint and Microsoft 365 settings policies show the name inforcer gives them.

Piped tenants are documented one by one, each with its own Graph data (no names carry over between tenants or calls). Pass a directory as `-OutputPath` when piping several tenants: a file path works for one tenant only, and a second piped tenant stops with an `OutputPathIsFileForSeveralTenants` error before anything is fetched for it.

> **Personal data:** written documents can contain names and UPNs (for example assignment and group details). See [Personal data](#personal-data).

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/tenants`, `GET /beta/baselines`, `GET /beta/tenants/{tenantId}/policies`; with `-Baseline` also `GET /beta/tenants/{tenantId}/alignmentDetails`.
**Required API scope(s) (API key, beta)**: `Tenants.Read` + `Baselines.Read` + `tenants.policies.Read`
**Endpoints on v1**: `GET /v1/tenants`, `GET /v1/tenants/{msTenantId}`, `GET /v1/baselines`, `GET /v1/tenants/{msTenantId}/policies`; with `-Baseline` also `GET /v1/tenants/{msTenantId}/alignmentDetails`
**Required API client permission(s) (v1)**: Tenants + Baselines + Policies (+ Align) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

</details>

The HTML output features a modern admin dashboard design with a collapsible sidebar navigation, search, tag filtering, dark/light mode toggle, and hide-empty-fields toggle. All output is self-contained (no external dependencies or CDN links).

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|--------------|
| **Format** | String | No | Output format: `Html` (default), `Markdown`, `Excel`. Excel creates an .xlsx workbook with one sheet per product (requires `ImportExcel` module). |
| **TenantId** | Object | Yes | Tenant to document (Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only). Aliases: `ClientTenantId`, `MsTenantId`. |
| **OutputPath** | String | No | Directory to write the output files to (auto-named `{TenantName}-Documentation.{ext}`). With a single `-Format` and a path that has a file extension, it is the output file itself; that works for one tenant only (see above). **No default** — omit it and no files are written; the DocModel is returned instead. |
| **Show** | Switch | No | Open the generated HTML in the default browser, each file once per call (also when tenants are piped). Requires `-OutputPath` and `-Format Html`. **Defaults to on interactively, off in CI** (`CI`, `TF_BUILD`, `GITHUB_ACTIONS`, `GITLAB_CI`, `JENKINS_URL`, `TEAMCITY_VERSION`, `BUILDKITE`). `-Show` forces it, `-Show:$false` suppresses it; an explicit value always wins. |
| **SettingsCatalogPath** | String | No | Path to a local `settings.json` for Intune Settings Catalog name resolution. When omitted, the latest data is downloaded from the [IntuneSettingsCatalogData](https://github.com/royklo/IntuneSettingsCatalogData) GitHub release and cached at `~/.inforcercommunity/data/settings.json` (~65 MB). The cache is used as is for 24 hours; after that the module checks the release and downloads only when a newer catalog exists. A download replaces the cache only when it is a valid catalog of at most 512 MB. Offline, the cached copy is used, or raw setting IDs when there is none. |
| **FetchGraphData** | Switch | No | Signs in to Microsoft Graph interactively for the exported tenant (or reuses an existing Graph session for that tenant that already has the scopes), then resolves IDs to names: assignment groups and filters, scope tags, and the groups, directory roles, named locations and applications in Conditional Access policies. Requests `Directory.Read.All`, `Policy.Read.All` and `DeviceManagementConfiguration.Read.All`. Requires the `Microsoft.Graph.Authentication` module; without it, or when sign-in fails, raw IDs are kept with a warning. See [Graph integration](#graph-integration--fetchgraphdata). |
| **Baseline** | String[] | No | Filter to policies belonging to one or more baselines (names or IDs). Several baselines read the tenant once and produce one DocModel, or one `{TenantName}-{Baseline}-Documentation` file, per baseline. Policies are matched by id, by name only when there is no id. A same-named policy whose product, category or description differs is not used in its place, and one that still matches several is left out; both are named in a warning. A baseline that cannot be resolved or holds no policies is an error (`BaselineFilterFailed`); the other baselines are still exported. |
| **Tag** | String | No | Filter to policies with a specific inforcer tag (case-insensitive). |

<details>
<summary>Examples</summary>

```powershell
# Return the DocModel only (no file written)
Export-InforcerTenantDocumentation -Format Html -TenantId 'Contoso'

# Write HTML documentation to ./docs
Export-InforcerTenantDocumentation -Format Html -TenantId 'Contoso' -OutputPath ./docs

# Several tenants: pass a directory, one file per tenant
Get-InforcerTenant | Export-InforcerTenantDocumentation -Format Html -OutputPath ./docs -Show:$false

# Generate Markdown with baseline filter
Export-InforcerTenantDocumentation -Format Markdown -TenantId 'Contoso' -Baseline "Production"

# Generate Excel workbook with one sheet per product
Export-InforcerTenantDocumentation -Format Excel -TenantId 'Contoso'

# Full HTML with Graph data resolution (group names, filter names, scope tags)
Connect-Inforcer -ApiKey $key -Region uk -FetchGraphData
Export-InforcerTenantDocumentation -Format Html -TenantId 'Contoso' -FetchGraphData

# Filter by tag
Export-InforcerTenantDocumentation -Format Html -TenantId 'Contoso' -Tag "Tier 1"
```

</details>

### Output

With `-OutputPath`: returns `FileInfo` objects for the exported file(s). Without it: no files are written and the DocModel (hashtable) is returned instead, so the tenant configuration can be read without producing artefacts. HTML output opens in the default browser automatically in an interactive session, and not on a CI runner — see `-Show`.

- **Excel:** values that start with `=` are written as text with a leading apostrophe (`'=…`), so a value from a tenant never runs as a formula, and web addresses are not turned into links.
- **Markdown:** `&`, `<` and `>` in table cells, the tenant name and policy headings are written as `&amp;`, `&lt;` and `&gt;`; they look the same once rendered.
- **HTML:** names with quotes or markup show as plain text (search highlight and filters included).

### HTML features

- Modern glassmorphism sidebar with collapsible Product > Category > Policy hierarchy
- Tag filter pills for AND/OR filtering by inforcer tags
- Real-time search bar with text highlighting
- Dark/Light mode toggle (persisted via localStorage)
- Hide empty fields toggle (on by default, scoped to Basics/Settings sections only)
- Show metadata toggle for @odata properties
- Back-to-top floating button
- Notch-style status bar showing tenant/baseline name and policy count
- Collapsible long values with Expand/Collapse button
- Collapsible code blocks for detection/remediation scripts (PowerShell/Bash syntax highlighting), compliance rules JSON (JSON syntax highlighting), and macOS/iOS `.mobileconfig` payloads (decoded from base64 to the plist XML, with XML syntax highlighting)
- Binary base64 fields are left as base64 rather than decoded into unreadable text — `hashedScriptContent` is a digest, not a script
- Code blocks keep their original indentation and scroll horizontally; lines are never re-wrapped or broken mid-identifier
- Friendly setting names — camelCase property names converted to Title Case (e.g., `allowBluetooth` → "Allow Bluetooth")
- Categories sorted alphabetically, grouped by platform
- Policy tags shown inline as blue-bordered badges
- "None" displayed for policies without assignments

### Graph integration (`-FetchGraphData`)

When `-FetchGraphData` is specified, the cmdlet signs in to Graph for the exported tenant (or reuses a Graph session for that tenant that already has the three scopes) and builds its name maps fresh for every tenant:

| Graph call | Resolves | Delegated scope |
|------------|----------|-----------------|
| `POST /v1.0/directoryObjects/getByIds` (up to 1000 IDs per request) | Groups and users in assignments and Conditional Access | `Directory.Read.All` |
| `GET /v1.0/roleManagement/directory/roleDefinitions` | Directory roles in Conditional Access, built-in and custom | `Directory.Read.All` |
| `GET /v1.0/servicePrincipals?$filter=appId in (…)` (15 IDs per request) | Applications in Conditional Access; a built-in name list is used only for apps the tenant does not return | `Directory.Read.All` |
| `GET /v1.0/identity/conditionalAccess/namedLocations` | Named locations in Conditional Access | `Policy.Read.All` |
| `GET /beta/deviceManagement/assignmentFilters` | Assignment filters | `DeviceManagementConfiguration.Read.All` |
| `GET /beta/deviceManagement/roleScopeTags` | Scope tags | `DeviceManagementConfiguration.Read.All` |

- The Graph tenant is validated against the inforcer tenant's `msTenantId`.
- Throttling (`429`), server errors (`5xx`) and network failures are retried. A refused call (`401`/`403`) is not retried: a warning names the likely missing scope and those names stay as raw IDs.
- A list stops at 10,000 items, with a warning when that cuts it short.

### Value enrichment

Applied automatically (no `-FetchGraphData` required):
- Conditional Access camelCase property names are mapped to friendly labels (e.g., `includeGroups` → "Include Groups")
- Authentication combination values are mapped to readable names (e.g., `windowsHelloForBusiness` → "Windows Hello for Business")
- ISO 8601 durations are converted to friendly text (e.g., `PT0S` → "0 (immediate)", `P30D` → "30 days")
- Settings Catalog is only loaded when Intune/Defender policies (policyTypeId 10) are present

---

## Compare-InforcerEnvironments

Compares what the policies of two tenants, baselines or baseline backups configure, setting by setting, for every product. It does not matter what a policy is called or which policy holds a setting. With `-OutputPath` it writes one HTML page that works offline, `-AgentFile` writes the same comparison as JSON, and without `-OutputPath` it returns the comparison as a hashtable. Everything follows from fixed rules.

Source and destination are collected at the same time (the destination in a background runspace), so a comparison takes about as long as its slower side; the destination's warnings appear after the source's progress lines.

The two sides may use different logins: pass `-SourceSession` from an API-key `Connect-Inforcer -PassThru` and `-DestinationSession` from a client-credentials one (or the reverse).

A baseline without a tenant (`-SourceBaselineId` alone) is compared itself, your own or a shared one, and needs an API client; with an API key its owner tenant is read. Baselines come from inforcer's stored copy, which has no assignments, and a tenant on the other side is then read from it too. It does not have the users of Conditional Access policies either; a tenant that is read live does.

A policy type inforcer could not read on one side is left out on both, and the page says so. Things that have another ID in every tenant are compared by name where the data has it (named locations, authentication strengths, labels, the tenant's own ID); for groups, users and apps that takes `-FetchGraphData`.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/tenants`, `GET /beta/baselines`, `GET /beta/tenants/{tenantId}/policies` per side; with a baseline also `GET /beta/tenants/{tenantId}/alignmentDetails`.
**Required API scope(s) (API key, beta)**: `Tenants.Read` + `Baselines.Read` + `tenants.policies.Read`
**Endpoints on v1**: `GET /v1/tenants`, `GET /v1/tenants/{msTenantId}`, `GET /v1/baselines`, `GET /v1/tenants/{msTenantId}/policies` per side; with a tenant and a baseline also `GET /v1/tenants/{msTenantId}/alignmentDetails`; with a baseline or backup on a side `POST /v1/policySnapshots/search` and `POST /v1/policySnapshots/policyData` instead of the policies route
**Required API client permission(s) (v1)**: Tenants + Baselines + Policies (+ Align), and Backup & Restore + Intune Assignments with a baseline or backup *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|--------------|
| **SourceTenantId** | Object | No | Source tenant (Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only). Not needed with `-SourceBaselineId` or `-SourceBackupPath`. |
| **DestinationTenantId** | Object | No | Destination tenant (Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only). Not needed with `-DestinationBaselineId` or `-DestinationBackupPath`. |
| **SourceSession** | Hashtable | No | Session from `Connect-Inforcer -PassThru`. Defaults to current session. |
| **DestinationSession** | Hashtable | No | Session from `Connect-Inforcer -PassThru`. Defaults to current session. |
| **SourceBaselineId** | String | No | Baseline GUID or friendly name for the source tenant. Scopes comparison to only policies in this baseline. The destination is scoped to the same baseline unless `-DestinationBaselineId` is given: its other policies are searched for the settings of the baseline, but what else they set does not count. If the destination is not a member, it is compared in full, with a warning. |
| **DestinationBaselineId** | String | No | Baseline GUID or friendly name for the destination tenant. Scopes comparison to only policies in this baseline. Defaults to `-SourceBaselineId`. |
| **SourceBackupPath** | String | No | Backup from `Get-InforcerBaselinePolicies -OutputPath` as the source. Needs no session. |
| **DestinationBackupPath** | String | No | Backup as the destination. Needs no session. |
| **IncludingAssignments** | Switch | No | Also show who each policy is assigned to. Does not affect the score. |
| **FetchGraphData** | Switch | No | Sign in to Microsoft Graph for each tenant to resolve the names of groups, users, roles, locations, apps and assignment filters, and to get the rules and script of custom compliance policies. Requests `Directory.Read.All`, `Policy.Read.All` and `DeviceManagementConfiguration.Read.All`; a call Graph refuses leaves those names as raw IDs, with a warning. |
| **ExcludeOS** | String[] | No | OS/platform or product names to exclude. Case-insensitive contains matching, applied to both the product name (`Entra`, `Intune`, `Defender`, `Exchange`, `SharePoint`) and the category key, which is where the OS actually lives (`Windows`, `macOS`, `iOS/iPadOS`, `Android`). Examples: `'macOS'`, `'iOS'`, `'Android'`, `'Windows'`. |
| **PolicyNameFilter** | String | No | Only include policies whose name contains this string (case-insensitive). |
| **Migration** | Switch | No | You move from the source to the destination: the page also says what a Conditional Access change means and what to do. |
| **SettingsCatalogPath** | String | No | Path to a local `settings.json` for Intune Settings Catalog name resolution. When omitted, the latest data is downloaded from the [IntuneSettingsCatalogData](https://github.com/royklo/IntuneSettingsCatalogData) GitHub release and cached at `~/.inforcercommunity/data/settings.json` (~65 MB). The cache is used as is for 24 hours; after that the module checks the release and downloads only when a newer catalog exists. A download replaces the cache only when it is a valid catalog of at most 512 MB. Offline, the cached copy is used, or raw setting IDs when there is none. |
| **OutputPath** | String | No | Directory for the HTML report. **No default** — omit it and no file is written; the comparison model is returned instead. |
| **AgentFile** | String | No | File for the setting-by-setting comparison as JSON, for a script or AI agent. Overwritten when it exists; not with `-ExcludeOS` or `-PolicyNameFilter`. Holds every policy that is compared: with a baseline on a side, the policies in it; a destination that only takes over the baseline of the source is in it whole. Scripts and values of more than 2000 characters are in it as a hash, except lists in the Settings Catalog; the rules of a custom compliance policy are readable. |
| **Show** | Switch | No | Open the generated HTML in the default browser. Requires `-OutputPath`. **Defaults to on interactively, off in CI** (`CI`, `TF_BUILD`, `GITHUB_ACTIONS`, `GITLAB_CI`, `JENKINS_URL`, `TEAMCITY_VERSION`, `BUILDKITE`). `-Show` forces it, `-Show:$false` suppresses it; an explicit value always wins. |

<details>
<summary>Examples</summary>

```powershell
# Basic comparison (same inforcer account)
Compare-InforcerEnvironments -SourceTenantId 'Contoso' -DestinationTenantId 'Fabrikam'

# Cross-account comparison with Graph enrichment
$src = Connect-Inforcer -ApiKey $key1 -Region uk -PassThru
$dst = Connect-Inforcer -ApiKey $key2 -Region eu -PassThru
Compare-InforcerEnvironments -SourceTenantId 'Contoso' -DestinationTenantId 'Fabrikam' `
    -SourceSession $src -DestinationSession $dst -FetchGraphData

# Exclude macOS and filter by policy name
Compare-InforcerEnvironments -SourceTenantId 'Contoso' -DestinationTenantId 'Fabrikam' `
    -ExcludeOS 'macOS' -PolicyNameFilter 'Defender'

# Compare a baseline on both tenants (the destination is scoped to the same baseline)
Compare-InforcerEnvironments -SourceTenantId 'Contoso' -SourceBaselineId 'Tier 1 Foundations' `
    -DestinationTenantId 'Fabrikam'

# Compare a shared baseline with a tenant
Compare-InforcerEnvironments -SourceBaselineId 'Inforcer Blueprint Baseline - Tier 1 - Foundations' `
    -DestinationTenantId 'Fabrikam'

# Compare two baselines from different tenants
Compare-InforcerEnvironments -SourceTenantId 'Contoso' -SourceBaselineId 'Tier 1' `
    -DestinationTenantId 'Fabrikam' -DestinationBaselineId 'Tier 2'

# Move from an old baseline to a new one
Compare-InforcerEnvironments -SourceBaselineId 'Old Baseline' -DestinationBaselineId 'New Baseline' `
    -Migration -OutputPath ./reports

# Compare a saved baseline with another one, setting by setting
Compare-InforcerEnvironments -SourceBackupPath ./backup/baseline-Old.json `
    -DestinationBaselineId 'New Baseline' -AgentFile ./migration.json
```

</details>

### Output

With `-OutputPath`: returns a `FileInfo` object for the exported HTML report. Without it: no file is written and the comparison model (hashtable) is returned instead, so alignment scores can be read without producing artefacts. The report opens in the default browser automatically in an interactive session, and not on a CI runner — see `-Show`.

The hashtable holds `Complete` (false when a policy or policy type could not be read), `Notes` (what was left out), `AlignmentScore`, `TotalItems`, `Counters` (`Matched`, `Conflicting`, `SourceOnly`, `DestOnly`), `Products` (per product `Counters` and `Categories`, each with `ComparisonRows`), `ManualReview` (settings that are set more than once, and what is not in the data), the names of both sides and `GeneratedAt`. A row has `Name`, `SettingPath`, `Status`, `SourceValue`, `SourcePolicy`, `DestValue`, `DestPolicy` and `IsDeprecated`, and with `-IncludingAssignments` `SourceAssignment` and `DestAssignment`.

The alignment score is the part of all compared settings that is the same on both sides, in percent. There is no score when nothing could be compared. It is not the score inforcer shows in the portal, which counts policies.

The numbers in the `-AgentFile` are higher than on the page and in the hashtable. The file counts every property. The page joins a setting for the device with the same one for the user, and leaves out what configures nothing, such as descriptions and unset values.

A value that differs only in form counts as the same, and its row says so: capitals, spaces, the order of `a=1,b=2` pairs, and the order of user rights and of allow and block lists. In any other text or list the order counts. For rules with a priority, such as mail flow rules, the comparison looks at the order they run in, not at the number.

### HTML report

- **Overview**: the score, how many settings differ or are on one side only, and every product with something to show. What was left out is at the top.
- **Per product and policy type**: every setting that differs, with both values and the policies that hold it. Select a setting for its technical name and Microsoft's description. Intune and Defender settings are grouped by topic, tenant settings such as those of Entra ID and SharePoint stand in one table, other policies per policy. What the data does not have is marked, but does not count as a difference.
- **Conditional Access by topic**: what each side does for MFA, devices, risk and so on, with the policies behind it.
- **Scripts and uploaded profiles**: the full text; two versions stand side by side with the changed lines marked, in colour, with a copy button. The rules of a custom compliance policy are compared one by one. A password somebody left in a script is readable in the page, so share it with care.
- **Deprecated settings** and settings that are **set more than once** (another value in two or more policies on the same side): below the differences of the policy type they belong to.
- With `-IncludingAssignments` **Assignments**, which are then also shown with each policy. Policies that are not assigned can be left out.
- Search, a choice to show only different values, one side, what is the same or everything, and a light and dark mode that follow the system.

### Graph enrichment (`-FetchGraphData`)

When specified, connects to Microsoft Graph for each tenant (same scopes and retry rules as [Export](#graph-integration--fetchgraphdata)):
- Group and user IDs in assignments and Conditional Access resolved to display names (`POST /v1.0/directoryObjects/getByIds`), so the same group in two tenants counts as the same
- Role, named location and application names in Conditional Access
- Assignment filter IDs resolved to names
- Compliance policy detection rules (`rulesContent`) fetched per policy (`GET /beta/deviceManagement/deviceCompliancePolicies('{id}')`, `DeviceManagementConfiguration.Read.All`)
- Discovery scripts linked to parent compliance policies

---

## Get-InforcerSupportedEventType

Returns the list of supported audit event type names from the inforcer API (the live list; without a session, or when the call fails, the last list it got is returned, which is a built-in list of 80 until the first successful call). It also refreshes the `-EventType` tab completion of `Get-InforcerAuditEvent`. `Get-InforcerAuditEvent` itself no longer calls it.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/auditEvents/eventTypes`
**Required API scope(s) (API key, beta)**: `Audit.Read` *(not in the API team's published scope→route mapping — the route `/beta/auditEvents/eventTypes` is unmapped; `Audit.Read` is the assumed scope based on naming. Confirm with inforcer API team.)*
**Endpoints on v1**: `GET /v1/auditEvents/types`
**Required API client permission(s) (v1)**: Activity *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

</details>

No parameters.

<details>
<summary>Example</summary>

```powershell
Get-InforcerSupportedEventType
```

</details>

<details>
<summary>Example output</summary>

```
authentication
failedAuthentication
policyChange
userCreated
```

</details>

---

## Get-InforcerAssessment

Retrieves available assessments from the inforcer API. Returns a list of assessments that can be run against tenants via `Invoke-InforcerAssessment`.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/assessments`
**Required API scope(s) (API key, beta)**: `Assessments.Read`
**Endpoints on v1**: `GET /v1/assessments`
**Required API client permission(s) (v1)**: Tenant Assessment *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Output schema**: [Assessment](./API-REFERENCE.md#assessment)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **Format** | String | No | `Raw` (default). |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. JSON uses Depth 100. |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerAssessment
Get-InforcerAssessment -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
Name           : CIS Microsoft 365 Foundations Benchmark
Id             : assess-001
Description    : Checks M365 configuration against CIS benchmark controls.
AssessmentType : Compliance
Tags           : {CIS, M365}
LastUpdated    : 2025-01-15T00:00:00Z
Created        : 2024-06-01T00:00:00Z
```

</details>

---

## Invoke-InforcerAssessment

Runs an assessment against one or more inforcer tenants and outputs per-check results to the pipeline. Supports friendly assessment name resolution, multi-tenant execution, and optional HTML/CSV export.

Piped tenants are collected into one multi-tenant run, the same as passing them to `-TenantId`; a single piped tenant also adds `TenantId` to each check. With client credentials a throttled run (`429`) is retried after `Retry-After` and a `401` renews the token once; with an API key neither is retried. A run that answers with a redirect fails with a clear message.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/tenants`, `GET /beta/assessments`, `POST /beta/tenants/{tenantId}/assessments/{assessmentId}/runs`
**Required API scope(s) (API key, beta)**: `Tenants.Read` + `Assessments.Read` + `Assessments.Run`
**Endpoints on v1**: `GET /v1/tenants`, `GET /v1/assessments`, `POST /v1/tenants/{msTenantId}/assessments/{assessmentId}/runs`
**Required API client permission(s) (v1)**: Tenants + Tenant Assessment *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **TenantId** | Object[] | No | One or more tenants (Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only). Accepts arrays, friendly names and pipeline input: piped tenants are collected into one multi-tenant run. Required unless `-MultiTenant` is specified. Aliases: `ClientTenantId`, `MsTenantId`. |
| **AssessmentId** | String | Yes | Assessment ID or friendly name to run. |
| **MultiTenant** | Switch | No | Run the assessment against all tenants in the account. |
| **OutputPath** | String | No | File path for an export; the extension picks the format: `.html`/`.htm` (report, or a matrix report for several tenants) or `.csv` (with a tenant column for several tenants). Any other extension, or a directory, fails with `UnsupportedFormat`. Returns a `FileInfo`. CSV values that start with `=`, `+`, `-`, `@`, a tab or a carriage return get a leading `'`, so Excel shows them as text instead of running them as formulas. When omitted, results stream to the pipeline only. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. JSON uses Depth 100. |

<details>
<summary>Examples</summary>

```powershell
# Run against a single tenant
Invoke-InforcerAssessment -TenantId 'Contoso' -AssessmentId "CIS Microsoft 365 Foundations Benchmark"

# Run against all tenants
Invoke-InforcerAssessment -AssessmentId "assess-001" -MultiTenant

# Export results to HTML
Invoke-InforcerAssessment -TenantId 'Contoso' -AssessmentId "assess-001" -OutputPath C:\Reports\assessment.html

# Several tenants, CSV with a tenant column
Invoke-InforcerAssessment -TenantId 'Contoso', 'Fabrikam' -AssessmentId "assess-001" -OutputPath ./assessment.csv

# JSON output
Invoke-InforcerAssessment -TenantId 'Contoso' -AssessmentId "assess-001" -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
Status           : Pass
name             : Ensure MFA is enabled for all users
category         : Identity
subCategory      : Authentication
importance       : High
ObjectsEvaluated : 42
FindingsMessage  : All users have MFA enabled.
Scores           : {@{objectId=00000000-0000-0000-0000-000000000001; score=100; objectName=Contoso; ...}}
```

</details>

### Status values

`Status` is `Pass`, `Fail`, `InsufficientPermissions` or `Error`. The last two mean the API could not assess the check (missing permissions, or data that could not be read from the tenant). They are not counted as failures, and the HTML reports show them as **Not Assessed**. The compliance score is inforcer's own score with client credentials (the run's `summary.score`, the number the portal shows, rounded down to a whole percentage); with an API key, which has no score, it is `Pass ÷ (Pass + Fail)` to one decimal. Multi-tenant `-OutputType JsonObject` reports them per tenant as `NotAssessed`, next to `Passed` and `Failed`.

---

## Get-InforcerReportType

Lists available report types from the inforcer Reports API. The catalog is cached in the module session; pass `-Force` to refetch.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/reports/types`
**Required API scope(s) (API key, beta)**: `Reports.Read`
**Endpoints on v1**: `GET /v1/reports/types`
**Required API client permission(s) (v1)**: Reports *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Output schema**: [ReportType](./API-REFERENCE.md#reporttype)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **Key** | String | No | Filter to a single report type by key (case-insensitive). Aliases: `-Name`, `-ReportType`. |
| **Tag** | String | No | Filter to types containing the specified tag. |
| **OutputFormat** | String | No | Filter to types that support the specified output format. |
| **Force** | Switch | No | Bypass the in-memory cache and refetch the catalog. |
| **Format** | String | No | `Raw` (default). |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. JSON uses Depth 100. |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerReportType
Get-InforcerReportType -Key CopilotAdoption
Get-InforcerReportType -OutputFormat pdf
Get-InforcerReportType -Tag security
Get-InforcerReportType -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
Key            : CopilotAdoption
Name           : Copilot Adoption
Description    : Usage trends and adoption rates for Microsoft 365 Copilot.
Collatable     : True
OutputFormats  : csv, json
Tags           : Copilot, Productivity
Parameters     : report-period
```

</details>

---

## Invoke-InforcerReport

Queues one or more inforcer reports, polls the outputs endpoint until each run is terminal, and saves the outputs to disk. Use `-NoWait` to return immediately, or `-NoSave` to poll without downloading.

With client credentials, every tenant a run left out (an output missing in a requested format, or missing from the collated output) gets a warning with its report type and the API's reason, for example `Run <id> left out tenant <guid> for report ActiveUserCount: notAssessed.` Reasons: `tenantInaccessible`, `permissionDenied`, `notAssessed`, `baselineNotFound`, `dataLoadFailed`, `renderFailed`, `collationFailed`, `other` (more may be added).

Saving follows the [download rules](#download-rules) of `Save-InforcerReportOutput`: existing files are never overwritten. With client credentials a numeric `-TenantId` fails with an error that says to pass the Microsoft tenant ID (GUID) or tenant name (ErrorId `TenantResolutionFailed` here; the other cmdlets use `InvalidTenantId`).

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `POST /beta/reports/runs`, `GET /beta/reports/runs/{runId}/outputs`, `GET /beta/reports/runs/{runId}/outputs/{outputId}`, `GET /beta/tenants` *(GUID/name lookup)*
**Required API scope(s) (API key, beta)**: `Reports.Read` + `Reports.Run` + `Tenants.Read`†
**Endpoints on v1**: `POST /v1/reports/runs`, `GET /v1/reports/runs/{reportRunId}/outputs[/{outputId}]`, `GET /v1/tenants` (tenant name)
**Required API client permission(s) (v1)**: Reports + Tenants (only for a tenant name) *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

> † `Tenants.Read` is only consumed when `-TenantId` is a GUID or tenant name (which triggers `Resolve-InforcerTenantId`). Numeric `-TenantId` calls skip the tenant-list lookup.

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **ReportType** | String[] | Yes | One or more report type keys. Aliases: `-Key`. |
| **OutputFormat** | String[] | Yes | One or more output formats. Zip rules: 1 format broadcasts to all reports; N formats pair by index; any other count errors. |
| **TenantId** | Object[] | Yes | One or more tenants (Microsoft tenant ID (GUID) or tenant name; numeric Client Tenant ID with an API key only). Aliases: `ClientTenantId`, `MsTenantId`. |
| **ReportPeriod** | Int | No | Days for the `report-period` parameter. CopilotAdoption / ShadowAiDetection auto-default to 30. |
| **AssessmentId** | String | No | Required when `-ReportType Assessment`. The assessment identifier (alphanumeric string, not a GUID — inforcer assessment IDs look like `l1f8wd29pl44pp1j66r9`). Tab-completes against `Get-InforcerAssessment`. |
| **Parameter** | Hashtable | No | Escape hatch for future API parameters. Keys validated against the type's catalog entry. |
| **Collate** | Switch | No | Request a single cross-tenant output. Rejected when the type's catalog says `collatable: false`. |
| **NoWait** | Switch | No | Return immediately after `POST` with run identifiers. Skip polling and download. |
| **NoSave** | Switch | No | Poll until terminal but do not write files. Returns outputs metadata. |
| **Open** | Switch | No | After each output is saved, launch it with the OS default handler (`Invoke-Item`). Only `.csv`, `.json`, `.html`, `.htm`, `.pdf`, `.xlsx`, `.xml`, `.txt`, `.zip`, `.md` and `.tsv` files are launched; for any other extension (`.xls` included) the output folder is opened instead, with a warning. Ignored when `-NoWait` or `-NoSave` is also set (emits a warning). Aliases: `-Show`, `-ShowResult`. |
| **OutputPath** | String | No | Directory for downloaded outputs. Default: current working directory. Existing files are never overwritten (see [download rules](#download-rules)). |
| **TimeoutSeconds** | Int | No | Maximum wait per run when polling. Default: 600. |
| **PollIntervalSeconds** | Int | No | Initial poll interval (doubles up to 15s cap). Default: 2. |
| **Format** | String | No | `Raw` (default). |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. |

<details>
<summary>Examples</summary>

```powershell
# Single report, single tenant — saves ActiveUserCount-<id>.csv to the current directory
Invoke-InforcerReport -ReportType ActiveUserCount -OutputFormat csv -TenantId 'Contoso'

# Two reports, paired formats — TenantAuditReport→pdf, ActiveUserCount→csv
Invoke-InforcerReport -ReportType TenantAuditReport, ActiveUserCount -OutputFormat pdf, csv -TenantId 'Contoso'

# Cross-tenant, broadcast format — same csv format for both
Invoke-InforcerReport -ReportType CopilotAdoption -OutputFormat csv -TenantId 'Contoso', 'Fabrikam'

# Async — return RunIds immediately
Invoke-InforcerReport -ReportType ActiveUserCount -OutputFormat csv -TenantId 'Contoso' -NoWait

# Assessment report
Invoke-InforcerReport -ReportType Assessment -AssessmentId l1f8wd29pl44pp1j66r9 -OutputFormat pdf -TenantId 'Contoso'

# Save and immediately open the file with the OS default handler
Invoke-InforcerReport -ReportType TenantAuditReport -OutputFormat html -TenantId 'Contoso' -Open

# Discover-then-run pipeline — every Security-tagged type queued in one batch (Key alias on
# Get-InforcerReportType binds to -ReportType via ValueFromPipelineByPropertyName).
Get-InforcerReportType -Tag Security | Invoke-InforcerReport -OutputFormat csv -TenantId 'Contoso'

# JSON output
Invoke-InforcerReport -ReportType ActiveUserCount -OutputFormat csv -TenantId 'Contoso' -OutputType JsonObject
```

</details>

<details>
<summary>Example output (default sync + save)</summary>

```
RunId         : 00000000-0000-0000-0000-000000000009
ReportType    : ActiveUserCount
OutputFormat  : csv
TenantId      : 00000000-0000-0000-0000-000000000001
FilePath      : /path/to/output/ActiveUserCount_2026-06-26.csv
FileName      : ActiveUserCount_2026-06-26.csv
FileSize      : 12480
ContentType   : text/csv
```

</details>

<details>
<summary>Example output (-NoWait)</summary>

The POST response is intentionally minimal — `RunId` is the only property the API returns. Poll status with `Get-InforcerReportRun -RunId <id>` or `Get-InforcerReportRun -RunId <id> -Wait -IncludeOutputs`.

```
RunId : 00000000-0000-0000-0000-000000000009
```

</details>

---

## Get-InforcerReportRun

Lists report runs from the inforcer Reports API. The list endpoint has a ~4-minute propagation lag for fresh runs and a server-side 500-item / 7-day cap; use `-Wait` with `-RunId` to bypass the lag by polling the outputs endpoint directly.

With client credentials each run carries `failedTenants`: the tenants the run left out, each with `tenantId`, `reportType` and `reason`. It is empty while the run is running and can stay empty for a moment after the run finishes.

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/reports/runs`, `GET /beta/reports/runs/{runId}/outputs` *(with `-Wait` or `-IncludeOutputs`)*
**Required API scope(s) (API key, beta)**: `Reports.Read`
**Endpoints on v1**: `GET /v1/reports/runs`, `GET /v1/reports/runs/{reportRunId}/outputs`
**Required API client permission(s) (v1)**: Reports *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

**Output schema**: [ReportRun](./API-REFERENCE.md#reportrun)

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **RunId** | Guid | No | Filter to a single run. Required with `-Wait`. |
| **Wait** | Switch | No | Poll the outputs endpoint until the run is terminal (or `-TimeoutSeconds` elapses). |
| **IncludeOutputs** | Switch | No | Fetch outputs for every returned run. Adds one API call per run. |
| **TimeoutSeconds** | Int | No | Maximum wait when polling. Default: 600. |
| **PollIntervalSeconds** | Int | No | Initial poll interval. Default: 2. |
| **Format** | String | No | `Raw` (default). |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. |

<details>
<summary>Examples</summary>

```powershell
Get-InforcerReportRun
Get-InforcerReportRun -RunId 00000000-0000-0000-0000-000000000009
Get-InforcerReportRun -RunId 00000000-0000-0000-0000-000000000009 -Wait
Get-InforcerReportRun -IncludeOutputs
Get-InforcerReportRun -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

A run can batch multiple report types and output formats under a single `RunId`, so `ReportTypes` and `OutputFormats` are plural arrays.

```
RunId           : 00000000-0000-0000-0000-000000000009
Status          : completed
ReportTypes     : {activeusercount, globaladmins}
OutputFormats   : {csv}
TriggeredByType : user
CreatedAt       : 2026-06-26T14:01:23Z
CompletedAt    : 2026-06-26T14:01:29Z
OutputCount     : 2
```

</details>

---

## Save-InforcerReportOutput

Downloads a report output to disk. Pipeline-friendly: pipe output records from `Invoke-InforcerReport -NoSave` or `Get-InforcerReportRun -IncludeOutputs` to download every output in bulk.

### Download rules

These apply here and to the save step of `Invoke-InforcerReport`:

- **File name:** the server's `Content-Disposition` name (including the RFC 5987 form), reduced to a safe file name with no folder part. A name that starts with a dot gets a leading underscore (`.csv` becomes `_.csv`). `-FileName` replaces it; the server's name is then not used at all.
- **No overwrite:** an existing file is never replaced. When the name is taken, the output is saved as `name (1).ext`, `name (2).ext`, and so on.
- **Redirects:** the download carries your credential, so a redirect (HTTP 3xx) is not followed; it fails with `DownloadFailed_<status>` and a message naming the target.
- **Retries:** with client credentials a `401` renews the token and retries once. A `429` is not retried for downloads.
- **Windows:** saved files are marked as downloaded from the internet (`Zone.Identifier`), so Office opens them in Protected View.

> **Personal data:** saved outputs can contain names and UPNs. See [Personal data](#personal-data).

<details>
<summary>Endpoints, permissions and schemas</summary>

**Endpoints called (beta)**: `GET /beta/reports/runs/{runId}/outputs/{outputId}`
**Required API scope(s) (API key, beta)**: `Reports.Read`
**Endpoints on v1**: `GET /v1/reports/runs/{reportRunId}/outputs/{outputId}`
**Required API client permission(s) (v1)**: Reports *(unconfirmed, see [API client permissions](./API-REFERENCE.md#api-client-permissions-v1))*

</details>

| Parameter | Type | Mandatory | Description |
|-----------|------|-----------|-------------|
| **RunId** | Guid | Yes | The run identifier. Pipeline-bindable. |
| **OutputId** | String | Yes | The output identifier. Pipeline-bindable. Alias: `-Id`. |
| **ReportType** | String | No | Pipeline-bindable pass-through. Auto-populated when piped from `Invoke-InforcerReport -NoSave` or `Get-InforcerReportRun -IncludeOutputs`. Surfaced on the result object for parity with `Invoke-InforcerReport`. `$null` when called standalone. |
| **OutputFormat** | String | No | Pipeline-bindable pass-through. Same behavior as `-ReportType`. |
| **TenantId** | Object | No | Pipeline-bindable pass-through. Aliases: `ClientTenantId`, `MsTenantId`. Same behavior as `-ReportType`. |
| **OutputPath** | String | No | Target directory. Default: current working directory. Created if missing. Existing files are never overwritten. |
| **FileName** | String | No | Save under this name instead of the server's (made safe for the file system). The server's name is not written at all. |
| **OutputType** | String | No | `PowerShellObject` (default) or `JsonObject`. |

<details>
<summary>Examples</summary>

```powershell
# Single download
Save-InforcerReportOutput -RunId 00000000-0000-0000-0000-000000000009 -OutputId out-1

# Bulk download via pipeline
Invoke-InforcerReport -ReportType ActiveUserCount -OutputFormat csv -TenantId 'Contoso' -NoSave |
    Save-InforcerReportOutput -OutputPath ./reports

# Bulk download from every visible run
Get-InforcerReportRun -IncludeOutputs |
    ForEach-Object { $_.outputs } |
    Save-InforcerReportOutput -OutputPath ./bulk

# Own file name; result as JSON
Save-InforcerReportOutput -RunId 00000000-0000-0000-0000-000000000009 -OutputId out-1 -FileName users.csv -OutputType JsonObject
```

</details>

<details>
<summary>Example output</summary>

```
RunId         : 00000000-0000-0000-0000-000000000009
ReportType    : ActiveUserCount
OutputFormat  : csv
TenantId      : 00000000-0000-0000-0000-000000000001
FilePath      : /path/to/output/ActiveUserCount_2026-06-26.csv
FileName      : ActiveUserCount_2026-06-26.csv
FileSize      : 12480
ContentType   : text/csv
```

`OutputId` and `CorrelationId` are on the object too (`Select-Object *`). `TenantId`, `ReportType`, and `OutputFormat` are populated automatically when piped from `Invoke-InforcerReport -NoSave` or `Get-InforcerReportRun -IncludeOutputs`; they are `$null` when the cmdlet is called standalone with bare `-RunId` / `-OutputId`.

</details>

---

## See also

- **[API-REFERENCE.md](./API-REFERENCE.md)** — Detailed API schemas and response structures.
- **[README.md](../README.md)** — Installation and quick start.
- **[CONTRIBUTING.md](../CONTRIBUTING.md)** — How to contribute and report bugs.
- **Get-Help \<CmdletName\> -Full** — Full comment-based help in the module.
