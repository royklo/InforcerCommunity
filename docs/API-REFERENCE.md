# inforcer API Reference

This document describes the inforcer REST API endpoints, schemas, and response structures used by the InforcerCommunity PowerShell module.

> **Note**: This is a technical reference for the underlying API. For PowerShell cmdlet usage, see [CMDLET-REFERENCE.md](./CMDLET-REFERENCE.md).

---

## Table of Contents

<details>
<summary>Show the table of contents</summary>

- [Authentication](#authentication)
  - [Redirects](#redirects)
  - [Session caches](#session-caches)
- [API Scopes](#api-scopes) (API key, beta)
- [API client permissions (v1)](#api-client-permissions-v1)
- [v1 API (client credentials)](#v1-api-client-credentials)
  - [Token](#token)
  - [Response envelope](#response-envelope)
  - [Errors](#errors)
  - [Pagination](#pagination)
  - [Rate limits](#rate-limits)
  - [failedPolicyTypes](#failedpolicytypes)
  - [v1 endpoints](#v1-endpoints)
  - [Managing users (v1 only)](#managing-users-v1-only)
  - [Policy snapshots (v1 only)](#policy-snapshots-v1-only)
  - [SharePoint sites (v1 only)](#sharepoint-sites-v1-only)
  - [Threat detection and response (v1 only)](#threat-detection-and-response-v1-only)
  - [How v1 fields map to the module's names](#how-v1-fields-map-to-the-modules-names)
    - [Alignment details renames](#alignment-details-renames)
- [Beta endpoints](#beta-endpoints)
  - [Baselines](#baselines)
  - [Alignment Scores](#alignment-scores)
  - [Alignment Details](#alignment-details)
  - [Tenants](#tenants)
  - [Tenant Policies](#tenant-policies)
  - [Audit Events](#audit-events)
  - [Users](#users)
  - [Groups](#groups)
  - [Roles](#roles)
  - [Secure Scores](#secure-scores)
  - [Assessments](#assessments)
  - [Reports](#reports)
- [Schemas](#schemas)
  - [BaselineGroup](#baselinegroup)
  - [BaselineMember](#baselinemember)
  - [IncludedBaselineItem](#includedbaselineitem)
  - [AlignmentScore](#alignmentscore)
  - [Tenant](#tenant)
  - [TenantTag](#tenanttag)
  - [AlignmentSummary](#alignmentsummary)
  - [TenantLicense](#tenantlicense)
  - [Subscription](#subscription)
  - [Policy](#policy)
  - [PolicyTag](#policytag)
  - [EventType](#eventtype)
  - [AuditEvent](#auditevent)
  - [UserSummary](#usersummary)
  - [User](#user)
  - [UserLicense](#userlicense)
  - [CreatedUser](#createduser)
  - [UserUpdate](#userupdate)
  - [PasswordReset](#passwordreset)
  - [UserLicenseAssignment](#userlicenseassignment)
  - [UserGroupsChange](#usergroupschange)
  - [GroupMembersChange](#groupmemberschange)
  - [TenantUserOffboarding](#tenantuseroffboarding)
  - [SharePointSite](#sharepointsite)
  - [PolicySnapshot](#policysnapshot)
  - [TdrThreat](#tdrthreat)
  - [TdrIndicator](#tdrindicator)
  - [TdrLogEvent](#tdrlogevent)
  - [TdrAutoContainment](#tdrautocontainment)
  - [TemporaryAccessPass](#temporaryaccesspass)
  - [MailboxAction](#mailboxaction)
  - [Mailbox](#mailbox)
  - [UserAuthenticationMethod](#userauthenticationmethod)
  - [TenantGroupSummary](#tenantgroupsummary)
  - [TenantGroup](#tenantgroup)
  - [TenantRole](#tenantrole)
  - [TenantSecureScoreDetails](#tenantsecurescoredetails)
  - [TenantSecureScoreHistoryPoint](#tenantsecurescorehistorypoint)
  - [TenantSecureScoreControlProfile](#tenantsecurescorecontrolprofile)
  - [Assessment](#assessment)
  - [AssessmentCheck](#assessmentcheck)
  - [ReportType](#reporttype)
  - [ReportRun](#reportrun)
  - [ReportOutput](#reportoutput)
- [Microsoft Graph](#microsoft-graph) (optional, `-FetchGraphData`)
- [Response Wrapper](#response-wrapper-beta)
- [Error Responses](#error-responses-beta)

</details>

---

## Authentication

The module supports two logins; the API version follows from the login. Use `Connect-Inforcer` to establish a session before calling other cmdlets.

| | Client credentials (recommended) | API key (legacy) |
|---|---|---|
| Cmdlet | `Connect-Inforcer -ClientId <id> -ClientSecret <secret> [-Region] [-BaseUrl]` | `Connect-Inforcer -ApiKey <key> [-Region] [-BaseUrl]` |
| API | v1, `https://api-{region}.inforcer.com/v1` | beta, `https://api-{region}.inforcer.com/api/beta` |
| Credential | OAuth 2.0 client credentials: `POST https://api-{region}.inforcer.com/oauth/token` returns a 60-minute token, renewed automatically | API key |
| Header | `Authorization: Bearer <token>` | `Inf-Api-Key: <key>` |
| Not interchangeable | a token does not work on beta | a key does not work on v1 |

`Get-InforcerAuthHeader` is the only place the module builds either header. Secrets and tokens are held as SecureString and never written to output. The legacy API is due to be retired by inforcer (no date announced) and `Connect-Inforcer -ApiKey` warns about it. Regions: `anz`, `eu`, `uk`, `us`.

Permissions differ per login: key scopes for the API key ([API Scopes](#api-scopes)), API client permissions for client credentials ([API client permissions (v1)](#api-client-permissions-v1)).

### Redirects

Requests that carry the API key, the access token or the client secret never follow a redirect, on both logins: API calls, the token request, report-run polling, report downloads, assessment runs, the `Connect-Inforcer` key probe and the `-AssessmentId` tab completer of `Invoke-InforcerReport`. A `3xx` answer fails with a message that names the target, for example: "The API answered with a redirect (HTTP 302) to '…'. The module does not follow redirects, so credentials are never sent to another address. Check -BaseUrl or -Region." The best-effort report-catalog prime in `Connect-Inforcer` skips a redirect silently (verbose message only).

### Session caches

Cached per session and cleared by `Connect-Inforcer` and `Disconnect-Inforcer`:

| Cache | Filled by | Notes |
|-------|-----------|-------|
| Tenant list (`GET /tenants`) | `Get-InforcerTenantList` | Used to resolve tenant names (and GUIDs on beta). Plain `Get-InforcerTenant` always fetches the list fresh; `Get-InforcerTenant -TenantId` on beta reads the list again once per call. |
| Baseline list (`GET /baselines`) | `Get-InforcerBaselineList` | Used to resolve baseline names. `Get-InforcerBaseline` and `Get-InforcerAlignmentDetails` fetch fresh once per call and refresh the cache. |
| Report types (`GET /reports/types`) | `Connect-Inforcer` (best effort), `Get-InforcerReportType` | `Get-InforcerReportType -Force` refetches. |

---

## API Scopes

> Applies to API-key logins (beta API). For API clients see [API client permissions (v1)](#api-client-permissions-v1).

inforcer API keys are issued with one or more scopes. Each cmdlet and endpoint below lists its required scope(s). Request the narrowest scope that satisfies your use case; `Tenants.Read` is a broad scope that covers most tenant-related reads.

### Scope → Routes

<details>
<summary>Show details</summary>

| Scope | Routes |
|-------|--------|
| `Baselines.Read` | `/beta/baselines` |
| `Tenants.Read` | `/beta/baselines`, `/beta/alignmentScores`, `/beta/tenants`, `/beta/tenants/{tenantId}`, `/beta/tenants/{tenantId}/groups`, `/beta/tenants/{tenantId}/groups/{groupId}`, `/beta/tenants/{tenantId}/roles`, `/beta/tenants/{tenantId}/secureScores`, `/beta/tenants/{tenantId}/users`, `/beta/tenants/{tenantId}/users/{userId}` |
| `AlignmentScores.Read` | `/beta/alignmentScores` |
| `tenants.policies.Read` | `/beta/tenants/{tenantId}/policies`, `/beta/tenants/{tenantId}/alignmentDetails` |
| `Assessments.Read` | `/beta/assessments` |
| `Assessments.Run` | `/beta/tenants/{tenantId}/assessments/{assessmentId}/runs` |
| `Audit.Read` | `/beta/auditEvents/search`, `/beta/auditEvents/eventTypes` *(needs confirmation — see note below)* |
| `Tenants.Groups.Read` | `/beta/tenants/{tenantId}/groups`, `/beta/tenants/{tenantId}/groups/{groupId}` |
| `Tenants.Roles.Read` | `/beta/tenants/{tenantId}/roles` |
| `Tenants.SecureScores.Read` | `/beta/tenants/{tenantId}/secureScores` |
| `Tenants.Users.Read` | `/beta/tenants/{tenantId}/users`, `/beta/tenants/{tenantId}/users/{userId}` |
| `Reports.Read` | `/beta/reports/types`, `/beta/reports/runs`, `/beta/reports/runs/{runId}/outputs`, `/beta/reports/runs/{runId}/outputs/{outputId}` |
| `Reports.Run` | `/beta/reports/runs` *(POST only)* |

> **Note on `Audit.Read`**: The scope mapping provided by the inforcer API team lists `Audit.Read → /beta/assessments`, but `/beta/assessments` is already covered by `Assessments.Read`, and the module's audit cmdlets call `/beta/auditEvents/search` and `/beta/auditEvents/eventTypes`. This table assumes `Audit.Read` applies to the `/beta/auditEvents/*` routes. **This needs confirmation with the inforcer API team.**

</details>

### Cmdlet → Endpoints → Required Scopes

<details>
<summary>Show details</summary>

Built mechanically by tracing each public cmdlet through the module (including the `Resolve-InforcerTenantId` helper that hits `GET /beta/tenants` whenever `-TenantId` is passed as a GUID or tenant name). The minimum-scope column is the **narrowest** union; `Tenants.Read` alone is always sufficient for every route it covers, so you can collapse the narrow scopes into `Tenants.Read` if you prefer broader access.

| Cmdlet | Endpoints called | Minimum scopes |
|--------|------------------|----------------|
| `Connect-Inforcer` | `GET /beta/baselines` probe (a denied scope still connects, with a warning) and a best-effort `GET /beta/reports/types` to prime the report catalog | None |
| `Disconnect-Inforcer` | — | None |
| `Test-InforcerConnection` | `GET /beta/baselines` | `Baselines.Read` (or `Tenants.Read`); without it the test returns `False` |
| `Get-InforcerTenant` | `GET /beta/tenants` (fetched once per call, also for piped tenants) | `Tenants.Read` |
| `Get-InforcerBaseline` | `GET /beta/baselines` + `GET /beta/tenants` *(GUID/name lookup)* | `Baselines.Read` + `Tenants.Read`† |
| `Get-InforcerTenantPolicies` | `GET /beta/tenants/{tenantId}/policies` + `GET /beta/tenants` *(GUID/name lookup)* | `tenants.policies.Read` + `Tenants.Read`† |
| `Get-InforcerAlignmentDetails` | `GET /beta/baselines`, `GET /beta/alignmentScores`, `GET /beta/tenants`, `GET /beta/tenants/{tenantId}/alignmentDetails` | `Baselines.Read` + `AlignmentScores.Read` + `Tenants.Read` + `tenants.policies.Read` |
| `Get-InforcerAuditEvent` | `POST /beta/auditEvents/search` (one search; without `-EventType` no event-type filter is sent) | `Audit.Read` *(unmapped — see note above)* |
| `Get-InforcerSupportedEventType` | `GET /beta/auditEvents/eventTypes` | `Audit.Read` *(unmapped — see note above)* |
| `Get-InforcerUser` | `GET /beta/tenants/{tenantId}/users[/...] ` + `GET /beta/tenants` *(GUID/name lookup)*; `-IncludeAuthenticationMethods` has no beta equivalent (needs an API client) | `Tenants.Users.Read` + `Tenants.Read`† |
| `New-InforcerUser` | none: the beta API cannot create users (the cmdlet needs an API client) | not available with an API key |
| `Set-InforcerUser` | none: the beta API cannot update users, reset passwords or revoke sessions (the cmdlet needs an API client) | not available with an API key |
| `Get-InforcerGroup` | `GET /beta/tenants/{tenantId}/groups[/...] ` + `GET /beta/tenants` *(GUID/name lookup)* | `Tenants.Groups.Read` + `Tenants.Read`† |
| `Set-InforcerGroup` | none: the beta API cannot change groups (the cmdlet needs an API client) | not available with an API key |
| `Get-InforcerBaselinePolicies` | none: the beta API has no policy snapshot search (the cmdlet needs an API client) | not available with an API key |
| `Get-InforcerPolicySnapshot` | none: the beta API has no policy snapshot search (the cmdlet needs an API client) | not available with an API key |
| `Get-InforcerSharePointSite` | none: the beta API has no SharePoint endpoints (the cmdlet needs an API client) | not available with an API key |
| `Get-InforcerTdrThreat`, `Get-InforcerTdrIndicator`, `Get-InforcerTdrLog`, `Get-InforcerTdrAutoContainment`, `Set-InforcerTdrAutoContainment` | none: the beta API has no threat detection and response endpoints (the cmdlets need an API client) | not available with an API key |
| `Get-InforcerRole` | `GET /beta/tenants/{tenantId}/roles` + `GET /beta/tenants` *(GUID/name lookup)* | `Tenants.Roles.Read` + `Tenants.Read`† |
| `Get-InforcerSecureScore` | `GET /beta/tenants/{tenantId}/secureScores` + `GET /beta/tenants` *(GUID/name lookup)* | `Tenants.SecureScores.Read` + `Tenants.Read`† |
| `Get-InforcerAssessment` | `GET /beta/assessments` | `Assessments.Read` |
| `Invoke-InforcerAssessment` | `GET /beta/tenants`, `GET /beta/assessments`, `POST /beta/tenants/{tenantId}/assessments/{assessmentId}/runs` | `Tenants.Read` + `Assessments.Read` + `Assessments.Run` |
| `Export-InforcerTenantDocumentation` | `GET /beta/tenants`, `GET /beta/baselines`, `GET /beta/tenants/{tenantId}/policies`; with `-Baseline` also `GET /beta/tenants/{tenantId}/alignmentDetails` | `Tenants.Read` + `Baselines.Read` + `tenants.policies.Read` |
| `Compare-InforcerEnvironments` | `GET /beta/tenants`, `GET /beta/baselines`, `GET /beta/tenants/{tenantId}/policies` *(per side, both sides fetched at the same time)*; with `-SourceBaselineId`/`-DestinationBaselineId` also `GET /beta/tenants/{tenantId}/alignmentDetails` | `Tenants.Read` + `Baselines.Read` + `tenants.policies.Read` |
| `Get-InforcerReportType` | `GET /beta/reports/types` | `Reports.Read` |
| `Invoke-InforcerReport` | `POST /beta/reports/runs`, `GET /beta/reports/runs/{runId}/outputs`, `GET /beta/reports/runs/{runId}/outputs/{outputId}` + `GET /beta/tenants` *(GUID/name lookup)* | `Reports.Read` + `Reports.Run` + `Tenants.Read`† |
| `Get-InforcerReportRun` | `GET /beta/reports/runs`, `GET /beta/reports/runs/{runId}/outputs` *(with `-Wait` or `-IncludeOutputs`)* | `Reports.Read` |
| `Save-InforcerReportOutput` | `GET /beta/reports/runs/{runId}/outputs/{outputId}` | `Reports.Read` |

> The probes in `Connect-Inforcer` never fail the login on a denied scope; only a redirect (see [Redirects](#redirects)) or an invalid key does.
>
> † `Tenants.Read` is only consumed for the tenant-list lookup that `Resolve-InforcerTenantId` performs when `-TenantId` is a GUID or tenant name. If callers always pass a numeric Client Tenant ID, the `Tenants.Read` portion can be omitted.

</details>

---

## API client permissions (v1)

An API client (client credentials, v1 API) carries **permissions** instead of key scopes. They are granted per client in the inforcer portal (**Configure > REST API**, Permissions tab) and are resolved server side: the access token carries no scope or permission claims, so a client cannot read its own permissions. A client can also be restricted to specific tenants (Filters tab); a tenant outside the filter answers `404`.

The permission names below are the ones the portal shows (feature and grant). **The per-endpoint mapping is unconfirmed.** It is inferred from the permission names: the test client held all of these permissions at once, so no endpoint was checked against a single permission. Treat every row as *(unconfirmed)* until inforcer publishes the mapping, and grant the neighbouring permission if a call answers `403`.

### Permission → Routes

<details>
<summary>Show details</summary>

| Area / feature | Grant | v1 routes | Status |
|----------------|-------|-----------|--------|
| Tenants / Tenants | Read: View | `/v1/tenants`, `/v1/tenants/{msTenantId}`, `/v1/tenants/{msTenantId}/subscriptions`, `/v2/tenants` | unconfirmed |
| Tenants / Policies | Read: View | `/v1/tenants/{msTenantId}/policies` | unconfirmed |
| Tenants / SharePoint (name unconfirmed) | Read: View | `/v1/tenants/{msTenantId}/sharePoint/sites` (OneDrives also need `tenants:onedrive:view`) | not named in the spec |
| Tenants / Backup & Restore | Read: View | `POST /v1/policySnapshots/search`, `POST /v1/policySnapshots/policyData` (sets the tenants searched; within each tenant Intune policies also need **Tenants > Intune Assignments: View** and every other product **Tenants > Policies: View**) | named in the spec |
| Tenants / User & Group Management | Read: View | `/v1/tenants/{msTenantId}/users`, `/v1/tenants/{msTenantId}/users/{userId}`, `/v1/tenants/{msTenantId}/users/{userId}/authenticationMethods`, `/v1/tenants/{msTenantId}/users/{userId}/mailbox` (and its `autoReply`, `permissions`, `calendarAccess`, `mailGroups`, `inboxRules`), `/v1/tenants/{msTenantId}/users/{userId}/offboardings/{offboardingId}`, `/v1/tenants/{msTenantId}/groups`, `/v1/tenants/{msTenantId}/groups/{groupId}`, `/v1/tenants/{msTenantId}/groups/{groupId}/members` | unconfirmed |
| Tenants / User & Group Management | Write (grant name unconfirmed) | `POST /v1/tenants/{msTenantId}/users`, `PATCH /v1/tenants/{msTenantId}/users/{userId}`, `POST /v1/tenants/{msTenantId}/users/{userId}/password`, `POST /v1/tenants/{msTenantId}/users/{userId}/groups`, `POST /v1/tenants/{msTenantId}/groups/{groupId}/members`, `POST /v1/tenants/{msTenantId}/users/{userId}/revokeSessions`, `DELETE /v1/tenants/{msTenantId}/users/{userId}/authenticationMethods/{methodId}`, `DELETE /v1/tenants/{msTenantId}/users/{userId}/mfa`, `POST /v1/tenants/{msTenantId}/users/{userId}/assignLicenses`, `POST /v1/tenants/{msTenantId}/users/{userId}/authenticationMethods/temporaryAccessPasses`, `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/addressListVisibility`, `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/type`, `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/archive`, `PATCH`/`DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/forwarding`, `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/autoReply`, `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/emailAddresses`, `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/emailAddresses/{address}`, `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/permissions`, `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/permissions/{permission}/{trusteeId}`, `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/calendarAccess`, `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/calendarAccess/{trusteeId}`, `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/mailApps`, `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/mailGroups`, `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/mailGroups/{groupId}`, `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/inboxRules[/{ruleId}]`, `GET /v1/tenants/{msTenantId}/users/{userId}/mailbox/actions/{actionId}` | unconfirmed (which write grant) |
| Tenants / Entra Dashboard | Read: View | `/v1/tenants/{msTenantId}/secureScores`, `/v1/tenants/{msTenantId}/directoryRoles` | unconfirmed |
| Align / Baselines | Read: View | `/v1/baselines` | unconfirmed |
| Align / Align | Read: View | `/v1/alignmentScores`, `/v1/tenants/{msTenantId}/alignmentDetails` | unconfirmed |
| Assess / Tenant Assessment | Write: Run | `/v1/assessments`, `/v1/tenants/{msTenantId}/assessments/{assessmentId}/runs` | unconfirmed (whether listing needs the run grant) |
| Assess / Reports | Write: All (3 grants) | `/v1/reports/types`, `/v1/reports/runs`, `/v1/reports/runs/{reportRunId}/outputs`, `/v1/reports/runs/{reportRunId}/outputs/{outputId}` | unconfirmed (which of the 3 grants gates which route) |
| Configure / Activity | Read | `/v1/auditEvents/types`, `/v1/auditEvents/search` | unconfirmed |
| Copilot Manager / Copilot Manager | Write: Manage | none in the current spec; the module does not use it | n/a |
| TDR / Threats | Read: View (incidents) | `POST /v1/tdr/threats/search`, `/v1/tdr/threats/{threatId}` | the spec names `tdr:incidents:view`; portal grant name unconfirmed |
| TDR / Threats | Read: View (indicators) | `POST /v1/tdr/indicators/search`, `/v1/tdr/indicators/{indicatorId}` | the spec names `tdr:indicators:view`; portal grant name unconfirmed |
| TDR / Threats | Read: View (events) | `POST /v1/tdr/logs/search` | the spec names `tdr:events:view`; portal grant name unconfirmed |
| TDR / Auto remediation | Read: View, Write: Manage | `/v1/tenants/{msTenantId}/tdr/autoContainment` (GET: view, PATCH: manage) | the spec names `tdr:auto_remediation:view` and `tdr:auto_remediation:manage`; the portal calls the manage grant **TDR Auto-Remediation: Manage**, and the built-in Engineer role does not include it |

</details>

### Cmdlet → Endpoints → Required permissions (v1)

<details>
<summary>Show details</summary>

`msTenantId` is the Microsoft tenant ID. A GUID passed to `-TenantId` is used as is; only a tenant **name** costs a `GET /v1/tenants` lookup (cached per session), so **Tenants** is needed for names (marked †).

| Cmdlet | Endpoints called (v1) | Permissions |
|--------|-----------------------|-------------|
| `Connect-Inforcer` | `POST /oauth/token` (no permission needed; any valid client connects) and a best-effort `GET /v1/reports/types` to prime the report catalog | None |
| `Disconnect-Inforcer` | none | None |
| `Test-InforcerConnection` | `GET /v1/baselines` | Baselines; without it the test returns `False` |
| `Get-InforcerTenant` | `GET /v1/tenants`. `-TenantId <GUID>` makes only `GET /v1/tenants/{msTenantId}`; a name adds the cached list. `-IncludeSubscriptions` adds `GET /v1/tenants/{msTenantId}/subscriptions` per tenant | Tenants |
| `Get-InforcerBaseline` | `GET /v1/baselines` (+ `GET /v1/tenants` for a tenant name) | Baselines, Tenants† |
| `Get-InforcerTenantPolicies` | `GET /v1/tenants/{msTenantId}/policies` | Policies, Tenants† |
| `Get-InforcerAlignmentDetails` | `GET /v1/baselines`, `GET /v1/alignmentScores`, `GET /v1/tenants`, `GET /v1/tenants/{msTenantId}/alignmentDetails` | Baselines + Align + Tenants |
| `Get-InforcerAuditEvent` | `POST /v1/auditEvents/search` | Activity |
| `Get-InforcerSupportedEventType` | `GET /v1/auditEvents/types` | Activity |
| `Get-InforcerUser` | `GET /v1/tenants/{msTenantId}/users[/{userId}]`, `.../users/{userId}/authenticationMethods` (with `-IncludeAuthenticationMethods`), `.../users/{userId}/mailbox` and its `autoReply`, `permissions`, `calendarAccess`, `mailGroups`, `inboxRules` (with `-IncludeMailbox`) | User & Group Management, Tenants† |
| `New-InforcerUser` | `POST /v1/tenants/{msTenantId}/users` | User & Group Management (write), Tenants† |
| `Set-InforcerUser` | `PATCH /v1/tenants/{msTenantId}/users/{userId}`, `POST .../users/{userId}/assignLicenses` (with `-AddLicense`/`-RemoveLicense`), `POST .../users/{userId}/groups` (with `-AddGroup`/`-RemoveGroup`), the mailbox writes under `.../users/{userId}/mailbox/` (`type`, `archive`, `addressListVisibility`, `emailAddresses`, `autoReply`, `forwarding`, `permissions`, `calendarAccess`, `mailGroups`, `inboxRules`, `mailApps`; one per mailbox parameter, one for all mail apps), each followed by `GET .../users/{userId}/mailbox/actions/{actionId}` until done, `POST .../users/{userId}/password` (with `-Password`), `DELETE .../users/{userId}/authenticationMethods/{methodId}` (with `-RemoveAuthenticationMethod`), `DELETE .../users/{userId}/mfa` (with `-ResetMfa`), `POST .../users/{userId}/authenticationMethods/temporaryAccessPasses` (with `-TemporaryAccessPass`), `POST .../users/{userId}/revokeSessions` (with `-RevokeSessions`) | User & Group Management (write), Tenants† |
| `Get-InforcerGroup` | `GET /v1/tenants/{msTenantId}/groups[/{groupId}]`, `.../groups/{groupId}/members` (with `-Group`) | User & Group Management, Tenants† |
| `Set-InforcerGroup` | `POST /v1/tenants/{msTenantId}/groups/{groupId}/members`; `GET .../groups` only to resolve a group name | User & Group Management (write), Tenants† |
| `Get-InforcerSharePointSite` | `GET /v1/tenants/{msTenantId}/sharePoint/sites` (every page, per tenant) | SharePoint *(not named in the spec)*, OneDrive view (`tenants:onedrive:view`) for OneDrives, Tenants† |
| `Get-InforcerBaselinePolicies` | `POST /v1/policySnapshots/search` (every page), `POST /v1/policySnapshots/policyData` per 25 snapshots; `GET /v1/baselines` only to resolve a baseline name | Backup & Restore, plus Intune Assignments (Intune policies) and Policies (other products), Baselines (names only) *(unconfirmed)* |
| `Get-InforcerPolicySnapshot` | `POST /v1/policySnapshots/search` (every page); with `-IncludePolicyData` also `POST /v1/policySnapshots/policyData` per 25 snapshots; `GET /v1/baselines` only to resolve a baseline name | Backup & Restore, plus Intune Assignments (Intune policies) and Policies (other products), Tenants†, Baselines (names only) |
| `Get-InforcerTdrThreat` | `POST /v1/tdr/threats/search` (every page); `GET /v1/tdr/threats/{threatId}` with `-ThreatId` | Threats: incidents (`tdr:incidents:view`), Tenants† |
| `Get-InforcerTdrIndicator` | `POST /v1/tdr/indicators/search` (every page); `GET /v1/tdr/indicators/{indicatorId}` with `-IndicatorId` | Threats: indicators (`tdr:indicators:view`), Tenants† |
| `Get-InforcerTdrLog` | `POST /v1/tdr/logs/search` (once per tenant, per 24 hours of the range and per page of 500 events) | Threats: events (`tdr:events:view`), Tenants† |
| `Get-InforcerTdrAutoContainment` | `GET /v1/tenants/{msTenantId}/tdr/autoContainment` (once per tenant) | Auto remediation: view (`tdr:auto_remediation:view`), Tenants† |
| `Set-InforcerTdrAutoContainment` | `PATCH /v1/tenants/{msTenantId}/tdr/autoContainment` | Auto remediation: manage (`tdr:auto_remediation:manage`), Tenants† |
| `Get-InforcerRole` | `GET /v1/tenants/{msTenantId}/directoryRoles` | Entra Dashboard, Tenants† |
| `Get-InforcerSecureScore` | `GET /v1/tenants/{msTenantId}/secureScores` | Entra Dashboard, Tenants† |
| `Get-InforcerAssessment` | `GET /v1/assessments` | Tenant Assessment |
| `Invoke-InforcerAssessment` | `GET /v1/tenants`, `GET /v1/assessments`, `POST /v1/tenants/{msTenantId}/assessments/{assessmentId}/runs` | Tenants + Tenant Assessment |
| `Export-InforcerTenantDocumentation` | `GET /v1/tenants/{msTenantId}` (+ `GET /v1/tenants` for a tenant name), `GET /v1/baselines`, `GET /v1/tenants/{msTenantId}/policies` (+ `alignmentDetails` with `-Baseline`) | Tenants + Baselines + Policies (+ Align) |
| `Compare-InforcerEnvironments` | same as Export, per side; both sides are fetched at the same time. With a baseline or backup on a side: `POST /v1/policySnapshots/search` and `POST /v1/policySnapshots/policyData` instead of the policies route | Tenants + Baselines + Policies (+ Align); with a baseline or backup also Backup & Restore and Intune Assignments *(unconfirmed)* |
| `Get-InforcerReportType` | `GET /v1/reports/types` | Reports |
| `Invoke-InforcerReport` | `POST /v1/reports/runs`, `GET /v1/reports/runs/{reportRunId}/outputs[/{outputId}]`, `GET /v1/tenants`† | Reports, Tenants† |
| `Get-InforcerReportRun` | `GET /v1/reports/runs`, `GET /v1/reports/runs/{reportRunId}/outputs` | Reports |
| `Save-InforcerReportOutput` | `GET /v1/reports/runs/{reportRunId}/outputs/{outputId}` | Reports |

All rows are *(unconfirmed)* per the note above. For the legacy key scopes of the same cmdlets see [Cmdlet → Endpoints → Required Scopes](#cmdlet--endpoints--required-scopes) (API key).

</details>

---

## v1 API (client credentials)

The v1 API is inforcer's current public API (`inforcer | Public API`, OpenAPI 1.0.0). The module chooses it when you log in with `Connect-Inforcer -ClientId ... -ClientSecret ...` and maps every v1 response to the property names the beta API used (see `module/Private/ConvertFrom-InforcerV1Response.ps1`), so cmdlet output stays the same across both logins. The spec is public at `https://api-{region}.inforcer.com/v1/openapi.json`; a copy is tracked in [`openapi-snapshot-v1.json`](./openapi-snapshot-v1.json) and refreshed by the Powershell-Module-Automation workflows.

### Differences at a glance

<details>
<summary>Show details</summary>

| | v1 | beta (legacy) |
|---|----|---------------|
| Auth | `Authorization: Bearer <token>` | `Inf-Api-Key: <key>` |
| Base | `https://api-{region}.inforcer.com/v1` | `https://api-{region}.inforcer.com/api/beta` |
| Tenant identifier | `msTenantId` (Microsoft tenant GUID) | `clientTenantId` (inforcer numeric ID) |
| Success body | one named collection (`{ "tenants": [ ... ] }`); single objects bare | `{ "data": ..., "success": true }` |
| Error body | `application/problem+json` | `{ "success": false, "message", "errors" }` |
| Rate limit | 400 calls/minute per partner, `429` + `Retry-After` | 400 calls/hour per API key |
| Permissions | API client permissions + tenant filters | key scopes |
| Status | current | due to be retired (no date); bug fixes only |

</details>

### Token

```
POST https://api-{region}.inforcer.com/oauth/token
Content-Type: application/x-www-form-urlencoded

grant_type=client_credentials&client_id=<client id>&client_secret=<client secret>
```

Response: `{ "access_token": "...", "token_type": "Bearer", "expires_in": 3600 }`. The token lasts 60 minutes, has no refresh token and is bound to the region (`aud`). The module requests a new token when less than five minutes remain, and once after a `401`. The OpenAPI document needs no token.

### Response envelope

<details>
<summary>Show details</summary>

Every v1 response is an object holding **one named collection** and sometimes metadata: `tenants`, `policies`, `users`, `groups`, `members`, `roles`, `baselines`, `alignmentScores`, `assessments`, `reportRuns`, `outputs`, `reportTypes`, `auditEvents`, `eventTypes`. There is no `data` or `status` wrapper. Metadata keys the module knows: `continuationToken`, `userCount`, `groupCount`, `memberCount`, `failedPolicyTypes`, `failedTenants` (report runs and outputs). Single-object endpoints (tenant, user, group, secure scores, alignment details, assessment run) return the object itself. The module unwraps the collection, so cmdlets return the items directly.

`-OutputType JsonObject` shape:

- **v1:** a list result is always a JSON array, also with one item (including `Get-InforcerTenant`, `Get-InforcerRole` and the alignment table).
- **API key (beta):** a list of exactly one item can come back as a bare JSON object (for example `Get-InforcerTenant`, `Get-InforcerBaseline`, `Get-InforcerRole`, `Get-InforcerUser`, `Get-InforcerGroup`, `Get-InforcerAuditEvent` and the alignment table), as in 0.8.0.
- **Piped tenants** (`Get-InforcerTenant | Get-InforcerTenantPolicies -OutputType JsonObject`): one JSON array for the whole call, each item carrying `TenantId`, on both logins.
- Single-object results (`Get-InforcerSecureScore`, `Get-InforcerUser -UserId`, `Get-InforcerGroup -Group`) are one JSON object.

> The spec marks many fields *Required* that the documentation calls nullable (and a few are typed `unknown`: `alignedBaselineMsTenantId`, `baselineTenant`, an output's `msTenantId`). Do not read Required as non-null.

</details>

### Errors

<details>
<summary>Show details</summary>

Errors are `application/problem+json`: `type`, `title`, `status`, `detail`, `instance`; `400` adds `errors{}` with field messages.

| Status | Meaning | Module behaviour |
|--------|---------|------------------|
| 400 | Invalid request (`errors{}` lists the fields) | Error with title, detail and field messages |
| 401 | Token missing or expired | Token renewed once, request retried |
| 403 | Missing permission or tenant | Error showing the API's title and detail |
| 404 | Does not exist **or** outside the client's tenant filter | Error showing the API's title and detail (e.g. `Tenant not found`) |
| 409 | Conflict | On a v1 write (not a `GET`): retried twice, after `Retry-After` or else 8 s then 16 s, because Microsoft Entra refuses a write on a user that comes seconds after another one. Not retried: creating a user (a `409` there means the user principal name is taken), a `POST` search, and a read (a `409` there is a state, such as an offline mailbox). Then an error with the API's detail. |
| 429 | Rate limit | Waits for `Retry-After` (seconds or HTTP date, capped at 300 s), up to 3 retries. v1 only: with an API key (beta) the first `429` fails the call, as in 0.8.0. Report-file downloads are not retried on `429`. |
| 500 / 502 | Server error (assessment runs can return both) | Error with the API's detail |

API calls use ErrorId `ApiRequestFailed_<status>` on both APIs; report-file downloads use `DownloadFailed_<status>`.

</details>

### Pagination

Lists that page return `continuationToken`; pass it back until it is empty. Page sizes: users 200, groups 20, group members 100. `GET` endpoints take `continuationToken` in the query (users, groups, members); `POST /v1/auditEvents/search` takes it in the JSON body together with `pageSize`. `search` filters users and groups by text. `userCount`, `groupCount` and `memberCount` (nullable) give totals. The module follows tokens in `Invoke-InforcerPagedRequest` for both APIs and stops on an empty or repeated token.

### Rate limits

v1: **400 calls per minute per partner**, shared by every client of the partner. Beta: **400 calls per hour per API key**. A throttled v1 call answers `429` with `Retry-After`; the module waits (at most 300 s) and retries up to three times, also for assessment runs. Report-file downloads are not retried on `429`. An API-key (beta) call is not retried: it fails on the first `429`, as in 0.8.0. Anything that fans out per tenant (Export, Compare, piped tenants) costs one call per tenant.

### `failedPolicyTypes`

`GET /v1/tenants/{msTenantId}/policies` returns `{ "policies": [ ... ], "failedPolicyTypes": { ... } }`. A non-empty `failedPolicyTypes` means the result is partial (policy types that could not be read, with a reason); `Get-InforcerTenantPolicies` writes a warning for it. The route reads the tenant's current policies from Microsoft; `POST /v1/policySnapshots/search` reads inforcer's stored copy instead, faster and across tenants.

The v1 result holds the same policies as beta, Intune and Defender settings-catalog (`policyTypeId` 10) included (inforcer fixed the earlier gap on 2026-11-05, ENG-6967). A type inforcer could not read is listed in `failedPolicyTypes` with its reason, for example `"Cloud PC User Settings": "Insufficient permissions in the tenant"` (also when the tenant has no Windows 365 licence); beta leaves such types out without saying so. Also on v1: policy `id` is the Microsoft policy ID (beta: the inforcer ID), so the module keys on `policyData.id` where it can, and `GET /v1/baselines` `items` are policy categories (beta: item references).

### v1 endpoints

<details>
<summary>Show details</summary>

Every path in the v1 spec, its beta equivalent and the module cmdlet. The module writes version-neutral endpoints (`/tenants/{id}/policies`); `Get-InforcerBaseUrl` adds `/beta` or `/v1` and applies the renames `roles` → `directoryRoles`, `auditEvents/eventTypes` → `auditEvents/types` and query `customBaselineId` → `baselineId`.

| v1 path | Method | Beta equivalent | Cmdlet |
|---------|--------|-----------------|--------|
| `/v1/tenants` | GET | `/beta/tenants` | `Get-InforcerTenant` |
| `/v1/tenants/{msTenantId}` | GET | `/beta/tenants/{tenantId}` | `Get-InforcerTenant -TenantId` (the sanctioned use of this endpoint); also reached through it by Export and Compare |
| `/v1/tenants/{msTenantId}/subscriptions` | GET (`{ "subscriptions": [...] }`, all in one response) | none (v1 only) | `Get-InforcerTenant -IncludeSubscriptions` |
| `/v1/tenants/{msTenantId}/policies` | GET | `/beta/tenants/{tenantId}/policies` | `Get-InforcerTenantPolicies`, Export, Compare |
| `/v1/tenants/{msTenantId}/alignmentDetails` | GET (`baselineId` required) | `/beta/tenants/{tenantId}/alignmentDetails` (`customBaselineId`) | `Get-InforcerAlignmentDetails`; Export/Compare baseline scoping |
| `/v1/tenants/{msTenantId}/secureScores` | GET | `/beta/tenants/{tenantId}/secureScores` | `Get-InforcerSecureScore` |
| `/v1/tenants/{msTenantId}/users` | GET (`search`, `continuationToken`) | `/beta/tenants/{tenantId}/users` | `Get-InforcerUser` |
| `/v1/tenants/{msTenantId}/users` | POST (201 `{ id }`) | none (v1 only) | `New-InforcerUser` |
| `/v1/tenants/{msTenantId}/users/{userId}` | GET | `/beta/tenants/{tenantId}/users/{userId}` | `Get-InforcerUser -UserId` |
| `/v1/tenants/{msTenantId}/users/{userId}` | PATCH (JSON Merge Patch, 204) | none (v1 only) | `Set-InforcerUser` |
| `/v1/tenants/{msTenantId}/users/{userId}/authenticationMethods` | GET | none (v1 only) | `Get-InforcerUser -UserId -IncludeAuthenticationMethods` |
| `/v1/tenants/{msTenantId}/users/{userId}/authenticationMethods/{methodId}` | DELETE (204) | none (v1 only) | `Set-InforcerUser -RemoveAuthenticationMethod` |
| `/v1/tenants/{msTenantId}/users/{userId}/mfa` | DELETE (204) | none (v1 only) | `Set-InforcerUser -ResetMfa` |
| `/v1/tenants/{msTenantId}/users/{userId}/authenticationMethods/temporaryAccessPasses` | POST (201, pass) | none (v1 only) | `Set-InforcerUser -TemporaryAccessPass` |
| `/v1/tenants/{msTenantId}/users/{userId}/assignLicenses` | POST (204) | none (v1 only) | `Set-InforcerUser -AddLicense`/`-RemoveLicense` |
| `/v1/tenants/{msTenantId}/users/{userId}/groups` | POST (204) | none (v1 only) | `Set-InforcerUser -AddGroup`/`-RemoveGroup` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox` | GET | none (v1 only) | `Get-InforcerUser -UserId -IncludeMailbox` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/type` | PATCH (202 `{ actionId }`) | none (v1 only) | `Set-InforcerUser -MailboxType` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/archive` | PATCH (202 `{ actionId }`) | none (v1 only) | `Set-InforcerUser -EnableArchive` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/addressListVisibility` | PATCH (202 `{ actionId }`) | none (v1 only) | `Set-InforcerUser -HiddenFromAddressLists` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/emailAddresses` | POST (202 `{ actionId }`) | none (v1 only) | `Set-InforcerUser -AddEmailAddress`/`-PrimaryEmailAddress` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/emailAddresses/{address}` | DELETE (202 `{ actionId }`) | none (v1 only) | `Set-InforcerUser -RemoveEmailAddress` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/autoReply` | GET, PATCH (202 `{ actionId }`) | none (v1 only) | `Get-InforcerUser -IncludeMailbox`, `Set-InforcerUser -AutoReply` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/forwarding` | PATCH, DELETE (202 `{ actionId }`) | none (v1 only) | `Set-InforcerUser -ForwardTo`/`-RemoveForwarding` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/permissions` | GET, POST (202 `{ actionId }`) | none (v1 only) | `Get-InforcerUser -IncludeMailbox`, `Set-InforcerUser -GrantMailboxPermission` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/permissions/{permission}/{trusteeId}` | DELETE (202 `{ actionId }`) | none (v1 only) | `Set-InforcerUser -RemoveMailboxPermission` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/calendarAccess` | GET, POST (202 `{ actionId }`) | none (v1 only) | `Get-InforcerUser -IncludeMailbox`, `Set-InforcerUser -GrantCalendarAccess` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/calendarAccess/{trusteeId}` | DELETE (202 `{ actionId }`) | none (v1 only) | `Set-InforcerUser -RemoveCalendarAccess` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/mailApps` | PATCH (JSON Merge Patch, 202 `{ actionId }`) | none (v1 only) | `Set-InforcerUser -AllowMailApp`/`-BlockMailApp` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/mailGroups` | GET, POST (202 `{ actionId }`) | none (v1 only) | `Get-InforcerUser -IncludeMailbox`, `Set-InforcerUser -AddMailGroup` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/mailGroups/{groupId}` | DELETE (202 `{ actionId }`) | none (v1 only) | `Set-InforcerUser -RemoveMailGroup` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/inboxRules` | GET, DELETE (`all=true`, 202 `{ actionId }`) | none (v1 only) | `Get-InforcerUser -IncludeMailbox`, `Set-InforcerUser -RemoveAllInboxRules` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/inboxRules/{ruleId}` | DELETE (202 `{ actionId }`) | none (v1 only) | `Set-InforcerUser -RemoveInboxRule` |
| `/v1/tenants/{msTenantId}/users/{userId}/mailbox/actions/{actionId}` | GET | none (v1 only) | `Set-InforcerUser` (waits on every mailbox change) |
| `/v1/tenants/{msTenantId}/users/{userId}/offboardings/{offboardingId}` | GET | none (v1 only) | not used (the API cannot start or list offboardings) |
| `/v1/tenants/{msTenantId}/users/{userId}/password` | POST (204) | none (v1 only) | `Set-InforcerUser -Password` |
| `/v1/tenants/{msTenantId}/users/{userId}/revokeSessions` | POST (204) | none (v1 only) | `Set-InforcerUser -RevokeSessions` |
| `/v1/tenants/{msTenantId}/groups` | GET (`search`, `continuationToken`) | `/beta/tenants/{tenantId}/groups` | `Get-InforcerGroup` |
| `/v1/tenants/{msTenantId}/groups/{groupId}` | GET | `/beta/tenants/{tenantId}/groups/{groupId}` | `Get-InforcerGroup -Group` |
| `/v1/tenants/{msTenantId}/groups/{groupId}/members` | GET (`continuationToken`) | none (v1 only) | `Get-InforcerGroup -Group` (attached as members) |
| `/v1/tenants/{msTenantId}/groups/{groupId}/members` | POST (204) | none (v1 only) | `Set-InforcerGroup` |
| `/v1/tenants/{msTenantId}/sharePoint/sites` | GET (`search`, `siteType`, `pageSize` 1–200, `continuationToken`) | none (v1 only) | `Get-InforcerSharePointSite` |
| `/v1/policySnapshots/policyData` | POST (`ids`, 1–25 snapshot ids) | none (v1 only) | `Get-InforcerPolicySnapshot -IncludePolicyData`, `Get-InforcerBaselinePolicies`, `Compare-InforcerEnvironments` (baselines) |
| `/v1/policySnapshots/search` | POST (`msTenantIds`, `policyTypeName`, `product`, `primaryGroup`, `secondaryGroup`, `platform`, `operatingSystem`, `tags`, `baselineTags`, `baselineIds`, `pageSize`, `continuationToken`) | none (v1 only) | `Get-InforcerPolicySnapshot`, `Get-InforcerBaselinePolicies`, `Compare-InforcerEnvironments` (baselines) |
| `/v1/tdr/threats/search` | POST (`msTenantIds`, `statuses`, `severities`, `verdicts`, `dateFrom`, `dateTo`, `pageSize`, `continuationToken`) | none (v1 only) | `Get-InforcerTdrThreat` |
| `/v1/tdr/threats/{threatId}` | GET | none (v1 only) | `Get-InforcerTdrThreat -ThreatId` |
| `/v1/tdr/indicators/search` | POST (`msTenantIds`, `threatId`, `severities`, `alertTypes`, `dateFrom` and `dateTo` required, `pageSize`, `continuationToken`) | none (v1 only) | `Get-InforcerTdrIndicator` |
| `/v1/tdr/indicators/{indicatorId}` | GET | none (v1 only) | `Get-InforcerTdrIndicator -IndicatorId` |
| `/v1/tdr/logs/search` | POST (`msTenantId`, `dateFrom` and `dateTo` required, `logType`, `userPrincipalName`, `includeSimulated`, `pageSize`, `continuationToken`) | none (v1 only) | `Get-InforcerTdrLog` |
| `/v1/tenants/{msTenantId}/tdr/autoContainment` | GET, PATCH (JSON Merge Patch; optional `If-Match` with the `ETag` of a read) | none (v1 only) | `Get-InforcerTdrAutoContainment`, `Set-InforcerTdrAutoContainment` |
| `/v1/tenants/{msTenantId}/directoryRoles` | GET | `/beta/tenants/{tenantId}/roles` | `Get-InforcerRole` |
| `/v1/tenants/{msTenantId}/assessments/{assessmentId}/runs` | POST (synchronous) | `/beta/tenants/{tenantId}/assessments/{assessmentId}/runs` | `Invoke-InforcerAssessment` |
| `/v1/baselines` | GET (`baselineMsTenantId`) | `/beta/baselines` (`baselineTenantId`) | `Get-InforcerBaseline` |
| `/v1/alignmentScores` | GET | `/beta/alignmentScores` | `Get-InforcerAlignmentDetails` (table) |
| `/v1/assessments` | GET | `/beta/assessments` | `Get-InforcerAssessment` |
| `/v1/reports/runs` | GET, POST (202 `reportRunId`) | `/beta/reports/runs` | `Get-InforcerReportRun`, `Invoke-InforcerReport` |
| `/v1/reports/runs/{reportRunId}/outputs` | GET | `/beta/reports/runs/{reportRunId}/outputs` | `Get-InforcerReportRun`, `Invoke-InforcerReport` |
| `/v1/reports/runs/{reportRunId}/outputs/{outputId}` | GET (raw json/csv/html/pdf) | `/beta/reports/runs/{reportRunId}/outputs/{outputId}` | `Save-InforcerReportOutput`, `Invoke-InforcerReport` |
| `/v1/reports/types` | GET | `/beta/reports/types` | `Get-InforcerReportType` |
| `/v1/auditEvents/types` | GET (`{ "eventTypes": [ { "name" } ] }`) | `/beta/auditEvents/eventTypes` | `Get-InforcerSupportedEventType` |
| `/v1/auditEvents/search` | POST (`user`, `eventTypes`, `dateFrom`, `dateTo` in whole seconds, `pageSize`, `continuationToken`) | `/beta/auditEvents/search` | `Get-InforcerAuditEvent` |

One route also has a v2, which stands beside v1 and does not replace it:

| v2 path | Method | v1 route | Cmdlet |
|---------|--------|----------|--------|
| `/v2/tenants` | GET (`search`, `pageSize`, `continuationToken`) | `/v1/tenants` | not used yet (v2): see [GET /v2/tenants](#get-v2tenants) |

The v1 table is 58 paths and 69 operations (`/v1/reports/runs` has GET and POST, `/v1/tenants/{msTenantId}/users` GET and POST, `/v1/tenants/{msTenantId}/users/{userId}` GET and PATCH, `/v1/tenants/{msTenantId}/groups/{groupId}/members` GET and POST, `/v1/tenants/{msTenantId}/tdr/autoContainment` GET and PATCH, and the mailbox's `autoReply`, `forwarding`, `permissions`, `calendarAccess`, `mailGroups` and `inboxRules` two methods each). Path parameters are `msTenantId` (Microsoft tenant GUID), `userId` (Entra object ID), `methodId` (an authentication method's `id`; not always a GUID), `actionId` (a mailbox action's id), `permission` (`fullAccess`, `sendAs` or `sendOnBehalf`), `trusteeId` (the Entra object ID of the user holding a mailbox permission or calendar access), `address` (an email address), `ruleId` (an inbox rule's id, digits), `offboardingId`, `groupId`, `threatId` (uuid), `indicatorId` (opaque, up to 4096 characters; escape it in the path), `assessmentId`, `reportRunId` and `outputId`. Report runs are triggered with `{ "reports": [ { "type", "outputFormat", "collate", "parameters" } ], "msTenantIds": [ ... ] }` (beta: `tenants.includeTenants` with numeric IDs).

</details>

### Managing users (v1 only)

The beta API has no equivalent, so `New-InforcerUser`, `Set-InforcerUser` and `Get-InforcerUser -IncludeAuthenticationMethods` need an API client; an API-key login stops with `RequiresApiClient`.

#### `POST /v1/tenants/{msTenantId}/users`

Creates a Microsoft Entra user in the tenant.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

Body: the [UserUpdate](#userupdate) profile fields, of which `accountEnabled`, `displayName`, `mailNickname` and `userPrincipalName` are required, plus `passwordProfile` `{ password, forceChangePasswordNextSignIn }` (both required; the password must meet the tenant's password policy).

**Response**: `201` with [CreatedUser](#createduser) and a `Location` header. Errors: `400` (invalid field, with `errors{}`), `404` (tenant), `409` (for example the user principal name is taken).

#### `PATCH /v1/tenants/{msTenantId}/users/{userId}`

Updates a user's profile, manager and whether they can sign in. JSON Merge Patch (RFC 7396): a property left out is kept, `null` clears it. Microsoft Entra refuses most changes to a user who syncs from on-premises Active Directory; those are a `400` saying to change the user there.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

Body: [UserUpdate](#userupdate), at least one property. Sent as `application/json` (the API also takes `application/merge-patch+json`).

**Response**: `204` without a body; a `GET` (by id or in the list) can show the old values for a few seconds, until Microsoft Entra has the change everywhere. When the manager could not be changed but the other changes were saved, the API answers `502` with problem+json and `results[]`: one `{ step, status, title?, statusCode? }` per step (`profile`, `manager`). The module adds them to the error text as `Steps: profile: succeeded; manager: failed (reason)`.

#### `POST /v1/tenants/{msTenantId}/users/{userId}/password`

Sets a new password for the user, and can require them to change it when they next sign in. inforcer does not store or log the password. A user who syncs from on-premises Active Directory is a `400` saying to change the password there. A user Microsoft Entra does not let inforcer change at all, usually one with an admin role, is a `400` with Entra's reason as `detail`.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

Body: [PasswordReset](#passwordreset), both fields required.

**Response**: `204` without a body. Errors: `400` (missing field, or the password does not meet the tenant's password policy, in `errors.password`), `404` (tenant or user), `409` (Microsoft Entra reported a conflict, such as while it still applies another change; the module retries it).

#### `POST /v1/tenants/{msTenantId}/users/{userId}/revokeSessions`

Signs the user out of every session by revoking their refresh tokens and session cookies. Access tokens already issued stay valid until they expire, typically within 90 minutes. No body.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

**Response**: `204` without a body. Errors: `404` (tenant or user, `User not found`), `409` (Microsoft Entra reported a conflict, such as while it still applies another change; the module retries it).

`Set-InforcerUser` runs the steps of one call in this order: `PATCH` (when a profile field is passed), licences (when licences are added), adding to and removing from groups, the mailbox changes (each awaited before the next), licences (when only removed, so a mailbox is converted to shared before its licence goes), password, delete authentication methods (one call per id), MFA reset, revoke sessions, Temporary Access Pass (last, so a failed step never hides the pass). When a step fails the later ones are skipped, and the error (`UserUpdatePartlyApplied`) names the steps already done and the steps not done.

#### `GET /v1/tenants/{msTenantId}/users/{userId}/authenticationMethods`

Lists the sign-in methods the user has registered, such as their password, phones, Microsoft Authenticator and passkeys. Secrets such as passwords and Temporary Access Pass codes are never returned.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management *(unconfirmed)*

**Response**: `200` with `{ "authenticationMethods": [ ... ] }`, all methods in one response in no fixed order (see [UserAuthenticationMethod](#userauthenticationmethod)). `Get-InforcerUser -UserId -IncludeAuthenticationMethods` adds the array to the user as `authenticationMethods`.

#### `DELETE /v1/tenants/{msTenantId}/users/{userId}/authenticationMethods/{methodId}`

Deletes one of the user's sign-in methods, such as a phone, Microsoft Authenticator or a passkey, so it can no longer be used to sign in. `methodId` is the method's `id` from the list above; usually a GUID, but not for every type (a passkey's id is not).

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

**Response**: `204` without a body. Errors: `400` when the method is not `deletable` (reason in `errors.methodId`) or Microsoft Entra refuses it, for example the default method while another phone remains (reason in `detail`); `404` (tenant, user or method), `409` (Microsoft Entra reported a conflict, such as while it still applies another change; the module retries it). Microsoft Entra's reads lag its changes, so the list can still show a deleted method for a short time. `Set-InforcerUser -RemoveAuthenticationMethod` sends one call per id.

#### `DELETE /v1/tenants/{msTenantId}/users/{userId}/mfa`

Resets the user's MFA: deletes every authentication method that the list above returns with `deletable` true, in the order Microsoft Entra needs (an alternate mobile phone first, the default method last), so the user must register MFA again. The password is kept. A method already gone counts as deleted, so the call is safe to repeat.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

**Response**: `204` without a body, also when there was nothing to delete. A conflict in Microsoft Entra is a `409`, with `results[]` naming the conflicting method's reason as its `title`; the module retries it. When Microsoft Entra refuses a method the API answers `400` with problem+json and `results[]`: one `{ step, id, status, title? }` per method, `step` being the method's type and `title` the reason; `500` and `502` carry `results[]` too when methods were attempted. The module adds them to the error text as `Steps: phone <id>: succeeded; fido2 <id>: failed (reason)`. `404`: tenant or user.

#### `POST /v1/tenants/{msTenantId}/users/{userId}/assignLicenses`

Adds and removes the user's licences in one call. If any licence is refused, nothing changes. Removing a licence the user does not have succeeds. Adding a licence enables all its service plans, including any disabled on a licence the user already has. Adding a licence to a user with no usage location is a `400`.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

Body: [UserLicenseAssignment](#userlicenseassignment), at least one licence.

**Response**: `204` without a body. Errors: `400` (a licence with no free seat, not subscribed to, conflicting with the user's other licences, or given through a group; a refused request that both adds and removes is a `400` on `body`), `404` (tenant or user), `409` (Microsoft Entra reported a conflict, such as while it still applies another change; the module retries it).

The `skuId` of a licence comes from the tenant's subscriptions (`GET /v1/tenants/{msTenantId}/subscriptions`, [Subscription](#subscription), which also shows free seats) or from a user's `assignedLicenses` ([UserLicense](#userlicense)). The tenant record lists its licences by part number only (`sku`).

#### `POST /v1/tenants/{msTenantId}/users/{userId}/groups`

Adds the user to Microsoft Entra groups and removes them from others in one call. Each group is changed on its own, so a group that cannot be added does not stop the removals. A group the user is already in, or is not in, counts as done, so a request can be repeated. Members of role-assignable groups, dynamic groups, distribution lists and mail-enabled security groups cannot be changed. To move a user without leaving them in neither group, add first and remove in a second call once the add succeeded; `Set-InforcerUser` does this when both `-AddGroup` and `-RemoveGroup` are given.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

Body: [UserGroupsChange](#usergroupschange).

**Response**: `204` without a body; a change can take a few seconds to show in a GET. Errors: `400` (invalid request, or when some groups were changed and a group refused, a `results` list with each group and whether it was changed), `404` (tenant or user), `409` (Microsoft Entra reported a conflict; `results` when some groups were changed or the groups failed for different reasons; the module retries it), `502` (a service failed; `results` as for `409`).

#### `POST /v1/tenants/{msTenantId}/users/{userId}/authenticationMethods/temporaryAccessPasses`

Creates a Temporary Access Pass for the user and returns it. The pass is returned only in this response (sent with `Cache-Control: no-store`) and cannot be read again. A user has at most one pass, so a new one replaces any existing pass. The pass then appears in the authentication methods list and can be deleted like any other method.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

Body (optional): `{ lifetimeInMinutes (10 to 43200), usableOnce, startDateTime }`; a property left out takes the tenant's authentication methods policy default.

**Response**: `201` with [TemporaryAccessPass](#temporaryaccesspass). Errors: `400` on the property the policy does not allow (lifetime, start in the past, one-time use), or with the reason as `detail` when the policy does not allow a pass for the user at all (for example Temporary Access Pass is off in the tenant); `404` (tenant or user); `409` (Microsoft Entra reported a conflict, such as while it still applies another change; the module retries it). Policy changes in Microsoft Entra take effect after a short delay.

#### Mailbox changes: how every write works

Every mailbox write below is applied by Exchange Online after the response: the answer is `202` with `{ actionId }`, and [`GET .../mailbox/actions/{actionId}`](#get-v1tenantsmstenantidusersuseridmailboxactionsactionid) says when it has succeeded or failed. Changes to one mailbox run one at a time in the order they were accepted, each confirmed in Exchange before the next starts, so allow about a minute per change; an action still waiting an hour after it started fails with `MailboxBusy`. Every request queues a new action, also a repeat, so do not resend while one is queued or running. Repeating a change that is already in place succeeds. Common errors: `400` (also for a Global Administrator's mailbox, and for unknown body properties), `404` (tenant or user), `409`, `502`. A user with no mailbox is accepted with `202`, and the action then fails. `Set-InforcerUser` waits on each action (at most 5 minutes) before its next step.

**Required API scope(s)** for every mailbox route: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (read for GET, write for the rest) *(unconfirmed)*

#### `GET /v1/tenants/{msTenantId}/users/{userId}/mailbox`

The mailbox as Exchange Online holds it now ([Mailbox](#mailbox)). A user with no mailbox is a `404`. A user mailbox Exchange took offline, because the user has no licence that includes Exchange Online, is a `409` with the title `Mailbox offline` (on this route and the five lists below); assigning a licence within 30 days of its removal brings it back, or Exchange deletes it. `Get-InforcerUser -IncludeMailbox` adds it (with the five lists below) as `mailbox`.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management *(unconfirmed)*

#### `GET /v1/tenants/{msTenantId}/users/{userId}/mailbox/autoReply`

The automatic replies in the shape `PATCH` takes, so they can be read, changed and sent back (leave out the properties that are `null`). `simplified: true` means a message had formatting the API cannot keep (a link, table or colour) and is returned without it. `404` when the user has no mailbox.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management *(unconfirmed)*

#### `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/autoReply`

Turns automatic replies on (`alwaysEnabled`), schedules them (`scheduled`) or turns them off (`disabled`). `status` is always sent; Exchange sets the replies as a whole, so a property left out is not kept. `disabled` takes no other property and keeps the saved messages. Otherwise `internalReplyMessage` and `externalAudience` (`none`, `contactsOnly`, `all`) are needed, `externalReplyMessage` unless the audience is `none`, and `scheduled` needs `scheduledStartDateTime` and `scheduledEndDateTime` (with an offset, end after start and in the future). Messages up to 16000 characters, keeping only bold, italic, underline and text size.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

#### `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/type`

Converts the mailbox to a shared mailbox or back to a user mailbox. Body: `{ "type": "shared" }` or `{ "type": "user" }`. Converting to a user mailbox when the user has no licence that includes Exchange Online makes the action fail with `MailboxLicenseMissing` and changes nothing (Exchange would take the mailbox offline); assign the licence first, and allow a few minutes for a new licence to reach Exchange.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

#### `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/archive`

Turns on the mailbox's online archive. Body: `{ "enabled": true }` (JSON Merge Patch; `false` is a `400`, because the archive cannot be turned off here). An archive already on succeeds. Mail moves into the archive under the tenant's retention policy, not straight away. A user synced from on-premises is a `400`. The `archive` property of [Mailbox](#mailbox) shows whether it is on.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

#### `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/forwarding` and `DELETE` on the same path

`PATCH` forwards the mail to one user in the tenant (`recipientUserId`) or one address on a verified domain (`smtpAddress`), exactly one of them, with `keepCopy`. Setting one replaces the other. The mailbox's own user or address, a guest, a user with no email address and anything outside the verified domains are a `400`. `DELETE` stops forwarding (to a user and to an address).

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

#### `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/emailAddresses` and `DELETE .../emailAddresses/{address}`

`POST { address, primary }` adds an address on a domain verified in the tenant; `primary: true` also makes it the main one. `DELETE` removes one, given as is (`jo.bloggs@contoso.com`) or percent-encoded; the main and the sign-in address are a `400`, so after changing the main address wait for that action before removing the old one. A user synced from on-premises Active Directory is a `400` for both.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

#### `GET`, `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/permissions` and `DELETE .../permissions/{permission}/{trusteeId}`

`GET` lists who holds `fullAccess`, `sendAs` and `sendOnBehalf` (`{ permissions: [...], unreadPermissions: [...] }`, see [Mailbox](#mailbox)); a kind in `unreadPermissions` could not be read just now, so its holders are missing. A failed name lookup is a `502`. `POST { trusteeId, permission, automapping }` grants one to another user in the tenant (`automapping` only with `fullAccess`). `DELETE` removes one; an inherited permission fails, and a holder with `trusteeId` `null` (a group or deleted account) cannot be removed through the API.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (read for GET, write for the rest) *(unconfirmed)*

#### `GET`, `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/calendarAccess` and `DELETE .../calendarAccess/{trusteeId}`

`GET` lists who the calendar is shared with (`{ calendarAccess: [ { trusteeId, displayName, role } ] }`, in no fixed order). `role` is `reviewer` (sees events), `editor` (also creates, changes and deletes them), `delegate` (an editor who also receives meeting requests) or `other` (access set outside inforcer, such as free/busy only; it can be replaced or removed). `trusteeId` is `null` for a holder that is not a user (a group or deleted account), whose access cannot be changed, and also when Exchange could not look the holder up just now. A failed name lookup is a `502`. `POST { trusteeId, role }` shares the calendar with a member of the tenant (a guest or the mailbox's own user is a `400`) or changes the role of someone who already has access. `DELETE` takes the access away whatever the role; removing access the user does not have succeeds.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (read for GET, write for the rest) *(unconfirmed)*

#### `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/mailApps`

Allows or blocks the mail apps the mailbox can connect with. The body is a JSON Merge Patch with at least one of `outlookWeb` (also the new Outlook for Windows), `outlookDesktop` (classic Outlook for Windows), `outlookMac` (the new Outlook for Mac), `exchangeWebServices`, `imap`, `pop`, `outlookApp` (iOS and Android) and `otherMailApps` (Exchange ActiveSync), each `true` or `false`; apps left out keep their setting and `null` is refused. A tenant-wide policy can still block an app this allows. The current values are `mailApps` of [Mailbox](#mailbox). `Set-InforcerUser` sends `-AllowMailApp` and `-BlockMailApp` together in one request.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

#### `GET`, `POST /v1/tenants/{msTenantId}/users/{userId}/mailbox/mailGroups` and `DELETE .../mailGroups/{groupId}`

`GET` lists the distribution lists and mail-enabled security groups the user is a direct member of (`{ mailGroups: [ { id, displayName, mail, type } ] }`, `type` `distributionList` or `mailEnabledSecurity`; Microsoft 365 groups are left out; `404` only when the user is not in the tenant). `POST { groupId }` adds the user, `DELETE` removes them. Microsoft 365 groups, groups without an address and groups synced from on-premises are a `400`.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (read for GET, write for the rest) *(unconfirmed)*

#### `GET`, `DELETE /v1/tenants/{msTenantId}/users/{userId}/mailbox/inboxRules` and `DELETE .../inboxRules/{ruleId}`

`GET` lists the inbox rules, with where each forwards or redirects mail (`{ inboxRules: [...] }`, see [Mailbox](#mailbox)). `DELETE ...?all=true` removes every rule Exchange can remove (the junk filter and similar are kept); `DELETE .../{ruleId}` removes one, and a rule with `deletable: false` fails.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (read for GET, write for the rest) *(unconfirmed)*

#### `PATCH /v1/tenants/{msTenantId}/users/{userId}/mailbox/addressListVisibility`

Hides the user's mailbox from the address lists, or shows it again. Outlook's address book can take up to 48 hours to show the change. The current value is `hiddenFromAddressList` on [Mailbox](#mailbox).

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

Body (JSON Merge Patch): `{ "hidden": true }` or `{ "hidden": false }`. `hidden` cannot be cleared; other properties are a `400`.

**Response**: `202` with `{ actionId }`. Errors: `400` (also for a Global Administrator's mailbox), `404` (tenant or user), `409`, `502`.

There is no list of a user's mailbox actions: the `actionId` is the only way to follow one.

#### `GET /v1/tenants/{msTenantId}/users/{userId}/mailbox/actions/{actionId}`

Returns a queued mailbox change and where it has got to, whether it was asked for through the API or in inforcer. `Set-InforcerUser` polls it after every mailbox change (2, 4, 8, then every 15 seconds, at most 5 minutes) until it has succeeded or failed.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

**Response**: `200` with [MailboxAction](#mailboxaction). `404`: tenant, user or action.

#### `GET /v1/tenants/{msTenantId}/users/{userId}/offboardings/{offboardingId}`

An offboarding of the user and the progress of each step, whether it was started through the API or in inforcer. The API has no way to start an offboarding or list them, so the module does not use this route yet. An offboarding started before this route existed is a `404`.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management *(unconfirmed)*

**Response**: `200` with [TenantUserOffboarding](#tenantuseroffboarding). Errors: `404`, `409`, `500`.

#### `POST /v1/tenants/{msTenantId}/groups/{groupId}/members`

Adds users to a Microsoft Entra group and removes others from it in one call. Each user is changed on its own, so a user who cannot be added does not stop the removals. A user already in the group, or not in it, counts as done, so a request can be repeated. Role-assignable groups, dynamic groups, distribution lists and mail-enabled security groups cannot be changed. `Set-InforcerGroup` sends it.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: User & Group Management (write) *(unconfirmed)*

Body: [GroupMembersChange](#groupmemberschange).

**Response**: `204` without a body; a change can take a few seconds to show in a GET. Errors: `400` (invalid request or a group whose members cannot change; when some users were changed and one refused, a `results` list with each user), `404` (tenant or group), `409` (Microsoft Entra reported a conflict; `results` when some users were changed or the users failed for different reasons; the module retries it), `502` (a service failed; `results` as for `409`).

### Policy snapshots (v1 only)

#### `POST /v1/policySnapshots/search`

inforcer's latest snapshot of each current policy across `msTenantIds` or, without it, every tenant of the API client, a page at a time. It reads the copy inforcer stored at its last backup, not Microsoft, so it is faster than `GET /v1/tenants/{msTenantId}/policies` and searches across tenants, but a policy changed since then shows its earlier state; `lastVerifiedTimestamp` gives the age of each snapshot. Each snapshot holds the policy's metadata (name, type, category, timestamps), its own tags, the `baselineTags` it takes from the baselines its tenant is a member of, and the `baselines` it belongs to; not the policy's settings or assignments. Unlike `GET /v1/tenants/{msTenantId}/policies`, it returns Intune policies.

Every filter is optional; text filters match the whole value and ignore case (an unknown `policyTypeName` is a `400` "Unknown policy type", an unknown category value an empty page): `msTenantIds` (1–1000; an empty list is a `400`, leave it out for every tenant), `policyTypeName` (inforcer's type name, such as `Conditional Access Policy`), `product`, `primaryGroup`, `secondaryGroup`, `platform`, `operatingSystem`, `tags` and `baselineTags` (names, up to 32 characters each; any one matches) and `baselineIds` (up to 100; only a baseline tenant's policies belong to baselines). `pageSize` is 1–100 (default 100); a page holds fewer when it would pass about 90,000 characters of JSON or when policies the client may not read were left out, so page until `continuationToken` is `null`. Send the token with the same filters; it expires an hour after it was issued. Snapshots come grouped by tenant (tenants in no particular order) and by snapshot id within a tenant. `baselines` and `baselineIds` can trail a change to a baseline by up to a day. `Get-InforcerPolicySnapshot` sends it.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: Tenants > Backup & Restore: View (sets the tenants searched). Within each tenant Intune policies are returned only with Tenants > Intune Assignments: View and every other product only with Tenants > Policies: View; policies the client cannot read are left out without an error.

**Response**: `200` with `policySnapshots` ([PolicySnapshot](#policysnapshot)) and `continuationToken`. Errors: `400`, `403` (no Backup & Restore permission), `404`, `409`, `429`.

#### `POST /v1/policySnapshots/policyData`

The policy JSON of up to 25 snapshots, by their snapshot `id` from the search (not `policyId`): `{ "ids": [ ... ] }`, duplicates ignored. Each policy is as inforcer last captured it from Microsoft 365, without its assignments; its shape depends on the policy type. Same permissions as the search. An id that is unknown, deleted, has no stored JSON or is of a tenant or type the client cannot read goes into `notFoundIds`; a JSON that could not be read goes into `failedIds` (a retry may return it). `Get-InforcerPolicySnapshot -IncludePolicyData` sends it.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: as the search: Tenants > Backup & Restore: View, plus Intune Assignments (Intune) or Policies (other products).

**Response**: `200` with `policySnapshots` (`id`, `policy`), `notFoundIds` and `failedIds`, in the order requested. Errors: `400`, `403`, `429`.

### SharePoint sites (v1 only)

#### `GET /v1/tenants/{msTenantId}/sharePoint/sites`

A tenant's SharePoint sites (subsites among them) and OneDrives as inforcer last scanned them, a page at a time in a stable order, each with counts of its permission exceptions, sharing links and guests. `search` matches title or URL (ignoring case, up to 256 characters); `siteType` is `team`, `communication`, `other` or `onedrive` (a site whose type is not read yet is left out); `pageSize` 1–200 (default 100); send `continuationToken` with the same `search` and `siteType`. OneDrives are listed only when the client holds `tenants:onedrive:view` on the tenant; `oneDrivesHidden` says when they were left out. A tenant not enrolled for SharePoint scans, or whose enrolment is disabled, is a `404`; an enrolled tenant whose first full scan has not finished is a `409` with problem type `urn:inforcer:problem:sharepoint-tenant-not-scanned`. `Get-InforcerSharePointSite` sends it.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: not named in the spec; OneDrives also need `tenants:onedrive:view`.

**Response**: `200` with `sites` ([SharePointSite](#sharepointsite)), `lastScanAt` (when every scan stage last completed a pass; `null` until then), `oneDrivesHidden` and `continuationToken`. Errors: `400`, `403`, `404`, `409`, `429`.

### Threat detection and response (v1 only)

inforcer's threat detection and response (TDR) raises **indicators** (single detections, such as a sign-in through Tor) and groups a user's indicators into **threats** (incidents), and keeps the sign-in and audit **log events** it collected from the tenant. The beta API has no equivalent, so the `Get-InforcerTdr*` and `Set-InforcerTdr*` cmdlets need an API client; an API-key login stops with `RequiresApiClient`. A tenant needs a TDR or TDR Trial licence; a TDR Prospecting tenant is not available through the API.

#### `POST /v1/tdr/threats/search`

The threats open at any time between `dateFrom` and `dateTo`, newest first, across `msTenantIds` or, without it, every tenant the client may view TDR incidents on. Every filter is optional: `dateTo` defaults to now and `dateFrom` to 7 days before `dateTo`; `statuses` (`open`, `triaging`, `remediating`, `pendingReview`, `closed`), `severities` (`info`, `medium`, `high`, `critical`) and `verdicts` (`remediated`, `falsePositive`, `acceptedRisk`, `merged`, `benign`) take up to 50 values, `msTenantIds` up to 1000. `pageSize` is 1–500 (default 100); send `continuationToken` with the same filters for the next page. Threats spawned from another threat are not listed; read them by id. `Get-InforcerTdrThreat` sends it.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: Threats, view incidents (`tdr:incidents:view`)

**Response**: `200` with `threats` ([TdrThreat](#tdrthreat) without `summary` and `iocs`) and `continuationToken` (`null` on the last page). Errors: `400`, `403` (no TDR permission), `404` (an `msTenantId` outside the client's scope), `413` (body over 128 KiB), `502`.

#### `GET /v1/tdr/threats/{threatId}`

One threat with its AI-written `summary` and its `iocs`. A threat in a tenant outside the client's scope is a `404`, as is a missing one. `Get-InforcerTdrThreat -ThreatId` sends it.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: Threats, view incidents (`tdr:incidents:view`)

**Response**: `200` with [TdrThreat](#tdrthreat). Errors: `403`, `404`, `502`.

#### `POST /v1/tdr/indicators/search`

The indicators whose event happened between `dateFrom` and `dateTo`, newest first, each in its latest version within the range; an indicator with no event time is placed by when it was detected. `dateFrom` and `dateTo` are **required** and at most 30 days apart. Optional: `msTenantIds` (up to 1000), `threatId` (only the indicators behind that threat; a threat with more than 2000 indicators is a `400`, narrow it with `alertTypes`), `severities`, `alertTypes` (letters, digits and `_`, such as `TorExitNode`), `pageSize` 1–500 (default 100) and `continuationToken`. `Get-InforcerTdrIndicator` sends it, with the last 30 days when no dates are given, and splits a longer range into 30-day searches (newest first, duplicates on a window edge dropped). The `id` is base64url (`-`, `_`, no padding) of tenant, alert type and a hash, so it is safe in the path.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: Threats, view indicators (`tdr:indicators:view`)

**Response**: `200` with `indicators` ([TdrIndicator](#tdrindicator)) and `continuationToken`. Errors: `400`, `403`, `404` (an `msTenantId` or `threatId` outside the client's scope), `413`, `502`.

#### `GET /v1/tdr/indicators/{indicatorId}`

The latest version of one indicator. The id is opaque (a search result's `id` or a threat IoC's `indicatorId`): pass it as given, URL-escaped. `Get-InforcerTdrIndicator -IndicatorId` sends it.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: Threats, view indicators (`tdr:indicators:view`)

**Response**: `200` with [TdrIndicator](#tdrindicator). Errors: `403`, `404` (missing, or in a tenant outside the client's scope), `502`.

#### `POST /v1/tdr/logs/search`

One tenant's raw log events between `dateFrom` and `dateTo`, newest first: Microsoft Entra interactive and non-interactive user sign-ins, service principal sign-ins and directory audits, and Microsoft 365 audit events. Body: `msTenantId`, `dateFrom` and `dateTo` (all three required; at most 24 hours apart, and `dateFrom` within the last 30 days), `logType` (`all`, the default, `signIn`, `nonInteractiveSignIn`, `servicePrincipalSignIn`, `directoryAudit` or `m365Audit`), `userPrincipalName` (the user who signed in or acted; matched whole, without regard to case; a `400` with `servicePrincipalSignIn`), `includeSimulated` (default `false`: events a threat simulation wrote are left out), `pageSize` (1 to 500, default 100) and `continuationToken`. `Get-InforcerTdrLog` sends it, once per 24 hours of the range and per page of 500.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: Threats, view events (`tdr:events:view`)

**Rate limit**: on top of the 400 calls a minute every operation shares, each inforcer client gets 20 calls per 5 minutes and 1000 a day on this route, across all its API clients and the AI apps connected through inforcer's MCP; over the limit is a `429` with `Retry-After`.

**Response**: `200` with `events` ([TdrLogEvent](#tdrlogevent)) and `continuationToken` (`null` on the last page). Errors: `400` (a range over 24 hours, a `dateFrom` of 30 days ago or older, `userPrincipalName` with `servicePrincipalSignIn`), `403`, `404` (a tenant outside the client's scope), `413` (a body over 16 KiB), `429`, `502`, `504` (the search ran for more than 30 seconds: narrow the range or add a filter).

#### `GET /v1/tenants/{msTenantId}/tdr/autoContainment`

Whether auto-containment is on for a tenant and the settings that limit what it may do. Auto-containment lets inforcer act on the tenant by itself, such as blocking a user's sign-in. A tenant where it was never set up is not an error: `configured` and `enabled` are `false` and `settings` is `null`, and there is no `ETag`. `Get-InforcerTdrAutoContainment` sends it once per tenant and adds `msTenantId` to the result.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: Threats, view auto remediation (`tdr:auto_remediation:view`)

**Response**: `200` with [TdrAutoContainment](#tdrautocontainment) and an `ETag` header (absent when not configured). Errors: `403`, `404` (a tenant outside the client's scope, or without a TDR licence), `409`, `502`.

#### `PATCH /v1/tenants/{msTenantId}/tdr/autoContainment`

Turns auto-containment on or off and changes its settings, as a JSON Merge Patch (RFC 7396; `application/json` is accepted too): a property left out is kept. Body: `enabled` (boolean) and `settings` (`severityThreshold` `critical` or `high`; `allowedActions`, `allowedDeviceActions` (`isolateDevice`, `quarantineFile`, `fullScanClean`), `allowedTargets`, `deniedTargets`, each at most 50, `null` or empty to reset). On a tenant that is not configured, a request with `settings` sets it up and it stays off unless `enabled` is `true` too; `enabled: true` without `settings` there is a `409`. A setting left out then takes its default: `critical` and every list empty. `If-Match` with the `ETag` of a read makes the update fail with `412` when something changed since; without it the fields sent win. `Set-InforcerTdrAutoContainment` sends it without `If-Match`.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: Threats, manage auto remediation (`tdr:auto_remediation:manage`)

**Response**: `200` with [TdrAutoContainment](#tdrautocontainment) after the change and its new `ETag`. Errors: `400` (an unknown or read-only property), `403`, `404`, `409` (turned on without settings, or a concurrent change), `412`, `413` (body over 64 KiB), `502`.

### How v1 fields map to the module's names

<details>
<summary>Show details</summary>

| Object | v1 field → module property | No v1 equivalent / v1 only |
|--------|----------------------------|----------------------------|
| Tenant | `name` → `tenantFriendlyName`, `dnsName` → `tenantDnsName`; alignment summary `lastAlignmentTimestamp` → `lastAlignmentDateTime` | no `clientTenantId`; `authenticationMode` is v1 only and only on the single-tenant record (`-TenantId`) |
| Policy | `policyTypeName` → `inforcerPolicyTypeName` | `id` is the Microsoft policy ID; no `policyCategoryId` |
| Baseline | `baselineTenant{}` flattened to `baselineMsTenantId`, `baselineTenantFriendlyName`, `baselineTenantDnsName`; members `name`/`dnsName` → `tenantFriendlyName`/`tenantDnsName`; items `product`, `primaryGroup`, `secondaryGroup` → `policyCategory*` | no `baselineClientTenantId`; `description`, `isSharedCopy`, member `lastAlignmentScore` are v1 only |
| Alignment score | `tenantName` → `tenantFriendlyName`, `alignedBaselineId` → `baselineGroupId`, `alignedBaselineName` → `baselineGroupName`, `alignmentScore` → `score`, `lastAlignmentTimestamp` → `lastComparisonDateTime` | `msTenantId` replaces the numeric `tenantId` |
| Alignment details | buckets `matched`, `matchedWithAcceptedDeviations`, `deviated`, `missingFromTenant`, `additionalInTenant` → `matchedPolicies`, `matchedWithAcceptedDeviations`, `deviatedUnaccepted`, `missingFromSubjectUnaccepted`, `additionalInSubjectUnaccepted`; `tenantDataTimestamp` → `subjectDataTimestamp`; per-policy `displayName` → `policyName`, `tenantPolicies` → `matchingSubjectPolicies`; more renames in [Alignment details renames](#alignment-details-renames) | compared policies are richer (diffs, similar policies) |
| User | list `groupCount`/`roleCount` → `groups`/`roles` | list has counts, not arrays |
| Group, role, secure score, assessment, report type, audit event type | unchanged | audit events lack `clientId` and `message`; v1 lists the event types a partner can use (191 on 2026-11-05); beta's list is older (147) and also holds internal types and types still in development |
| Assessment run | `assessmentId` → `assessment` | |
| Report run / output | `reportRunId` → `runId`; output `msTenantId` → `tenantId` (`null` = collated); `failedTenants[].msTenantId` → `tenantId` | |

</details>

#### Alignment details renames

<details>
<summary>Show details</summary>

Inside a v1 `alignmentDetails` response the module also renames these fields (`ConvertFrom-InforcerV1Response`):

| Where | v1 field → module property |
|-------|----------------------------|
| `metrics` | `matched` → `matchedPolicies`, `deviated` → `deviatedPolicies`, `missingFromTenant` → `recommendedPoliciesFromBaseline`, `additionalInTenant` → `customerOnlyPolicies` |
| Compared policy | `displayName` → `policyName`, `policyTypeName` → `inforcerPolicyTypeName`, `tags` → `policyTags`, `tenantPolicies` → `matchingSubjectPolicies`, `variables` → `matchingVariables` |
| Matching tenant policy (`matchingSubjectPolicies[]`) | `tags` → `policyTags` |
| Variable (`matchingVariables[]`) | `name` → `variableName`, `tenantValue` → `subjectValue` |
| Diff (`policyDataDiff`, `policyAssignmentsDiff`) | `tenantValue` → `subjectValue` |
| Accepted deviation | `acceptedTimestamp` → `acceptedDateTime`, `reason` → `acceptedReason` |
| Similar policy | `name` → `policyName`, `categoryName` → `policyCategoryName` |

</details>

---

## Beta endpoints

> Endpoints below are the legacy beta API (API-key login). The same cmdlets call the v1 equivalents listed in [v1 endpoints](#v1-endpoints) on a client-credentials login.

### Baselines

#### GET /beta/baselines

<details>
<summary>Show details</summary>

Retrieves baseline groups and their members.

**Cmdlet**: `Get-InforcerBaseline`

**Required API scope(s)**: `Baselines.Read` (or `Tenants.Read`)

| Parameter | Location | Required | Type | Description |
|-----------|----------|----------|------|-------------|
| baselineTenantId | query | No | integer | Filter baseline groups by baseline tenant ID. If not provided, all baseline groups are returned. |

**Response**: Array of [BaselineGroup](#baselinegroup)

</details>

---

### Alignment Scores

#### GET /beta/alignmentScores

Retrieves alignment scores for tenants.

**Cmdlet**: `Get-InforcerAlignmentDetails`

**Required API scope(s)**: `AlignmentScores.Read` (or `Tenants.Read`)

**Response**: Array of [AlignmentScore](#alignmentscore)

---

### Alignment Details

#### GET /beta/tenants/{tenantId}/alignmentDetails

<details>
<summary>Show details</summary>

Compares one tenant against one baseline and returns the per-policy result.

**Cmdlet**: `Get-InforcerAlignmentDetails -BaselineId`; also `Export-InforcerTenantDocumentation -Baseline` and `Compare-InforcerEnvironments -SourceBaselineId`/`-DestinationBaselineId` (to list the baseline's policies)

**Required API scope(s)**: `tenants.policies.Read`

| Parameter | Location | Required | Type | Description |
|-----------|----------|----------|------|-------------|
| tenantId | path | Yes | integer | Client Tenant ID of the subject tenant. |
| customBaselineId | query | Yes | string (guid) | The baseline to compare against (v1: `baselineId`). |

**Response**: `{ data: { metrics, completedAt, alignment } }`. `alignment` holds the arrays `matchedPolicies`, `matchedWithAcceptedDeviations`, `deviatedUnaccepted`, `missingFromSubjectUnaccepted` and `additionalInSubjectUnaccepted`. v1 uses other names, mapped by the module (see [Alignment details renames](#alignment-details-renames)).

</details>

---

### Tenants

#### GET /beta/tenants

Retrieves all tenants.

**Cmdlet**: `Get-InforcerTenant`

**Required API scope(s)**: `Tenants.Read`

**Response**: Array of [Tenant](#tenant)

---

#### GET /beta/tenants/{tenantId}

<details>
<summary>Show details</summary>

Retrieves a specific tenant by ID.

**Cmdlet**: `Get-InforcerTenant -TenantId`

**Required API scope(s)**: `Tenants.Read`

| Parameter | Location | Required | Type | Description |
|-----------|----------|----------|------|-------------|
| tenantId | path | Yes | integer | The unique identifier for the tenant (Client Tenant ID). |

**Response**: [Tenant](#tenant)

> **Implementation Note**: On beta the module uses `GET /beta/tenants` with client-side filtering for consistency and deduplication. On v1 the list holds the same fields; `-TenantId` calls `GET /v1/tenants/{msTenantId}`, which adds `authenticationMode`.

</details>

---

#### GET /v2/tenants

The tenants in the API client's scope, sorted by name, a page at a time. The spec is public at `https://api-{region}.inforcer.com/v2/openapi.json`. Differences from `GET /v1/tenants`:

- **Paged:** `pageSize` 1-200 (default 25) and `continuationToken`; send the same `search` with the token. v1 returns every tenant in one response.
- **`search`** matches the name or DNS name, ignoring case, up to 200 characters.
- **Shared tenants are listed.** Tenants of other clients that you can see through a Library subscription have `shared: true`; v1 leaves them out. `GET /v1/tenants/{msTenantId}` and the policy snapshot search accept a shared tenant, but its policies, users, groups, directory roles, Secure Score and SharePoint sites answer `404`.
- **`isBaseline` is called `baseline`.** The other fields are the same. `tags` are the tags of the client that owns the tenant.

**Cmdlet**: not used yet. `Get-InforcerTenant` reads `GET /v1/tenants`, so tenants piped from it are ones the other cmdlets can read.

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: Tenants *(unconfirmed)*

**Response**: `200` with `tenants` and `continuationToken` (`null` on the last page). Errors: `400`, `401`, `403`, `429`.

---

#### GET /v1/tenants/{msTenantId}/subscriptions

Lists the Microsoft products the tenant subscribes to, one entry per SKU with its seats totalled across every subscription to that product. v1 only.

**Cmdlet**: `Get-InforcerTenant -IncludeSubscriptions` (adds them as `subscriptions`)

**Required API scope(s)**: not available with an API key (beta).
**Required API client permission(s)**: Tenants *(unconfirmed)*

**Response**: `{ "subscriptions": [ Subscription ] }` ([Subscription](#subscription)), all in one response. Errors: `404` (tenant), `409` (the request conflicts with the tenant's current state; the spec gives no detail), `502`.

---

### Tenant Policies

#### GET /beta/tenants/{tenantId}/policies

<details>
<summary>Show details</summary>

Retrieves policies for a specific tenant.

**Cmdlet**: `Get-InforcerTenantPolicies`

**Required API scope(s)**: `tenants.policies.Read`

| Parameter | Location | Required | Type | Description |
|-----------|----------|----------|------|-------------|
| tenantId | path | Yes | integer | The unique identifier for the tenant. |

**Response**: Array of [Policy](#policy)

</details>

---

### Audit Events

#### GET /beta/auditEvents/eventTypes

Retrieves available event types for filtering audit events.

**Cmdlet**: `Get-InforcerSupportedEventType` (also feeds `-EventType` tab completion of `Get-InforcerAuditEvent`)

**Required API scope(s)**: `Audit.Read` *(needs confirmation — see [API Scopes](#api-scopes))*

**Response**: Array of [EventType](#eventtype)

---

#### POST /beta/auditEvents/search

<details>
<summary>Show details</summary>

Searches the activity log with optional filters.

**Cmdlet**: `Get-InforcerAuditEvent`

**Required API scope(s)**: `Audit.Read` *(needs confirmation — see [API Scopes](#api-scopes))*

**Request Body**:

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| eventTypes | string[] | No | Event types to filter by (e.g., `authentication`, `failedAuthentication`). |
| dateFrom | string (date-time) | No | Start of date/time range (inclusive). ISO 8601 format. |
| dateTo | string (date-time) | No | End of date/time range (inclusive). ISO 8601 format. |
| pageSize | integer | No | Number of results per page. Default: 100. |
| continuationToken | string | No | Token for pagination (returned in previous response). |
| user | string | No | Filter by user (UPN). Sent for `Get-InforcerAuditEvent -User`. |

**Example Request**:

```json
{
  "eventTypes": ["authentication", "failedAuthentication"],
  "dateFrom": "2026-02-01T00:00:00Z",
  "dateTo": "2026-02-26T23:59:59Z",
  "pageSize": 50
}
```

**Response**: Paginated array of [AuditEvent](#auditevent) with `continuationToken`

`Get-InforcerAuditEvent` sends one search per call. Without `-EventType` it omits `eventTypes` and the API searches every type; events come back in the API's order.

</details>

---

### Users

#### `GET /beta/tenants/{tenantId}/users`

<details>
<summary>Show details</summary>

Returns a paginated list of user summaries for a tenant.

**Required API scope(s)**: `Tenants.Users.Read` (or `Tenants.Read`)

| Parameter | In | Type | Required | Description |
|-----------|----|------|----------|-------------|
| `tenantId` | path | integer | Yes | inforcer tenant ID. |
| `search` | query | string | No | Server-side search filter. |
| `continuationToken` | query | string | No | Token to continue a previous page. |

**Response**: Paginated array of [UserSummary](#usersummary) with `continuationToken` and `totalCount` at the response root level (siblings of `data`).

</details>

#### `GET /beta/tenants/{tenantId}/users/{userId}`

<details>
<summary>Show details</summary>

Returns full detail for a single user.

**Required API scope(s)**: `Tenants.Users.Read` (or `Tenants.Read`)

| Parameter | In | Type | Required | Description |
|-----------|----|------|----------|-------------|
| `tenantId` | path | integer | Yes | inforcer tenant ID. |
| `userId` | path | string (GUID) | Yes | The user ID. |

**Response**: Single [User](#user) object.

</details>

### Groups

#### `GET /beta/tenants/{tenantId}/groups`

<details>
<summary>Show details</summary>

Returns a paginated list of Entra ID group summaries for a tenant.

**Required API scope(s)**: `Tenants.Groups.Read` (or `Tenants.Read`)

| Parameter | In | Type | Required | Description |
|-----------|----|------|----------|-------------|
| `tenantId` | path | integer | Yes | inforcer tenant ID. |
| `search` | query | string | No | Server-side search filter. |
| `continuationToken` | query | string | No | Token to continue a previous page. |

**Response**: Paginated array of [TenantGroupSummary](#tenantgroupsummary) with `continuationToken` and `totalCount` at the response root level (siblings of `data`).

</details>

#### `GET /beta/tenants/{tenantId}/groups/{groupId}`

<details>
<summary>Show details</summary>

Returns full detail for a single group including members.

**Required API scope(s)**: `Tenants.Groups.Read` (or `Tenants.Read`)

| Parameter | In | Type | Required | Description |
|-----------|----|------|----------|-------------|
| `tenantId` | path | integer | Yes | inforcer tenant ID. |
| `groupId` | path | string (GUID) | Yes | The group ID. |

**Response**: Single [TenantGroup](#tenantgroup) object.

</details>

### Roles

#### `GET /beta/tenants/{tenantId}/roles`

Returns the list of Entra ID directory role definitions for a tenant.

**Required API scope(s)**: `Tenants.Roles.Read` (or `Tenants.Read`)

| Parameter | In | Type | Required | Description |
|-----------|----|------|----------|-------------|
| `tenantId` | path | integer | Yes | inforcer tenant ID. |

**Response**: Array of [TenantRole](#tenantrole) objects.

### Secure Scores

#### `GET /beta/tenants/{tenantId}/secureScores`

Returns the current and historic Microsoft Secure Score for a tenant. Includes up to 90 days of daily score history, per-category scores, and actionable control profiles.

**Required API scope(s)**: `Tenants.SecureScores.Read` (or `Tenants.Read`)

| Parameter | In | Type | Required | Description |
|-----------|----|------|----------|-------------|
| `tenantId` | path | integer | Yes | inforcer tenant ID. |

**Response**: A single [TenantSecureScoreDetails](#tenantsecurescoredetails) object.

### Assessments

#### `GET /beta/assessments`

Lists the assessments that can be run (CIS, Essential Eight, custom, ...).

**Cmdlet**: `Get-InforcerAssessment`; `Invoke-InforcerAssessment` uses it to resolve an assessment name

**Required API scope(s)**: `Assessments.Read`

**Response**: Array of [Assessment](#assessment) objects.

#### `POST /beta/tenants/{tenantId}/assessments/{assessmentId}/runs`

<details>
<summary>Show details</summary>

Runs an assessment against one tenant and returns the results in the same response (no polling).

**Cmdlet**: `Invoke-InforcerAssessment`

**Required API scope(s)**: `Assessments.Run`

| Parameter | In | Type | Required | Description |
|-----------|----|------|----------|-------------|
| `tenantId` | path | integer | Yes | Client Tenant ID. |
| `assessmentId` | path | string | Yes | Assessment ID from `GET /beta/assessments` (an alphanumeric string, not a GUID). |

**Response**: `{ data: { assessment, name, results: [AssessmentCheck, ...] } }`. v1 (`POST /v1/tenants/{msTenantId}/assessments/{assessmentId}/runs`) answers `{ assessmentId, name, summary, results }`; `summary` is `{ total, assessed, passed, failed, notRun, score }`, where `score` is passed checks as a percentage of assessed checks, rounded down (`null` when nothing was assessed). `Invoke-InforcerAssessment` shows that score; beta has no summary, so the module computes `Pass ÷ (Pass + Fail)`. Runs can answer `500` or `502`. The module runs the request in a background runspace; on v1 it renews the token once after a `401` and honours `Retry-After` on a `429` (up to 3 times), and on both logins it refuses a redirect (see [Redirects](#redirects)).

</details>

### Reports

Beta endpoints for triggering and retrieving asynchronous report runs.

#### `GET /beta/reports/types`

Returns the catalog of available report types. Each entry advertises the report's key, supported output formats, whether it can be collated across tenants, accepted parameters, and tags.

**Required API scope(s)**: `Reports.Read`

**Cmdlet**: `Get-InforcerReportType`

**Response**: Array of [ReportType](#reporttype) objects (under `data`).

#### `POST /beta/reports/runs`

<details>
<summary>Show details</summary>

Queues one run, which can batch several report types and tenants, and returns its `runId`. With `collate: true` on a `collatable: true` type the run produces a single cross-tenant output instead of one output per tenant.

**Required API scope(s)**: `Reports.Run`

**Cmdlet**: `Invoke-InforcerReport`

**Request body**:

```json
{
  "reports": [
    {
      "type": "ActiveUserCount",
      "outputFormat": "csv",
      "collate": false,
      "parameters": { "report-period": "30" }
    }
  ],
  "tenants": { "includeTenants": [482, 483] }
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `reports[].type` | string | Yes | Report type key from `GET /reports/types`. Case-insensitive. |
| `reports[].outputFormat` | string | Yes | One of the `outputFormats` advertised by the type. Case-insensitive. |
| `reports[].collate` | boolean | No | When `true` on a `collatable: true` type, produces a single cross-tenant output. |
| `reports[].parameters` | object | No | Type-specific parameters (string-keyed, string-valued). Unknown keys are silently accepted today; the module rejects them client-side. |
| `tenants.includeTenants` | int[] | Yes | Numeric Client Tenant IDs. Duplicates are deduped by the server. |

**Response**: `{ data: { runId } }` (v1: `{ reportRunId }`, HTTP 202).

> **Known server-side bug**: Duplicate `(type, outputFormat)` entries currently render all duplicates in the last-listed format. The module deduplicates client-side before POST.

</details>

#### `GET /beta/reports/runs`

Lists report runs across all tenants the caller has visibility into. Server-side cap: `maxItems: 500`, last 7 days. Query parameters (`?status=`, `?since=`, `?limit=`, ...) are currently ignored — filter client-side.

**Required API scope(s)**: `Reports.Read`

**Cmdlet**: `Get-InforcerReportRun`

> **Propagation lag**: a newly-queued run does not appear in this list for ~4 minutes. For freshly-queued runs, poll `GET /beta/reports/runs/{runId}/outputs` directly (404 until terminal, 200 once complete).

**Response**: `{ data: { runs: [ReportRun, ...] } }`.

#### `GET /beta/reports/runs/{runId}/outputs`

<details>
<summary>Show details</summary>

Returns the list of outputs for a single terminal run. Used as the polling probe for run completion (bypasses the list-endpoint propagation lag).

**Required API scope(s)**: `Reports.Read`

**Cmdlet**: `Test-InforcerReportRunTerminal` *(private helper, used by `Invoke-InforcerReport` (default; not with `-NoWait`), `Get-InforcerReportRun -Wait`, and `Get-InforcerReportRun -IncludeOutputs`)*

| Parameter | In | Type | Required | Description |
|-----------|----|------|----------|-------------|
| `runId` | path | string (GUID) | Yes | The run identifier returned by `POST /reports/runs`. |

**Responses:**

| Code | Body | Meaning |
|------|------|---------|
| 200 | `{ data: { outputs: [ReportOutput, ...] } }` | Run is in a terminal state (`completed` or `completedWithErrors`) and outputs are available. |
| 200 | `{ data: { outputs: [] } }` | Run is visible to the API key, but **no outputs are within the key's tenant scope.** Collated outputs (covering multiple tenants) are only returned when the key covers every tenant the run targeted. |
| 404 | — | **Deliberately indistinguishable across four cases**: (1) run does not exist, (2) run belongs to a different client, (3) run is not in a terminal state (still `running`, or `failed`), (4) output ID does not belong to this run. Designed this way to avoid leaking run existence across clients. |

> **Polling implication**: `Invoke-InforcerReport` (default; not with `-NoWait`) and `Get-InforcerReportRun -Wait` cannot distinguish a still-running run from a `failed` run — both 404 indefinitely. The cmdlet times out cleanly after `-TimeoutSeconds`. To detect `failed` status, query `GET /beta/reports/runs` (subject to the 4-minute lag).

</details>

#### `GET /beta/reports/runs/{runId}/outputs/{outputId}`

<details>
<summary>Show details</summary>

Downloads the raw bytes of a single output. Returns proper MIME type and a `Content-Disposition: attachment; filename=...; filename*=UTF-8''...` header. No `Range` / `ETag` support — every fetch is a full GET.

**Required API scope(s)**: `Reports.Read`

**Cmdlet**: `Save-InforcerReportOutput`

| Parameter | In | Type | Required | Description |
|-----------|----|------|----------|-------------|
| `runId` | path | string (GUID) | Yes | Run identifier. |
| `outputId` | path | string | Yes | Output identifier from the outputs list. |

**404 is deliberately indistinguishable** across: run doesn't exist, run belongs to a different client, run isn't in a terminal state, output ID doesn't belong to the run, or the output's tenant is outside the key's tenant scope. Designed to avoid leaking run/output existence.

**Response**: Raw bytes (CSV, JSON, HTML, PDF, etc. depending on `outputFormat`).

**How the module saves the file** (`Save-InforcerReportOutput`, and the save step of `Invoke-InforcerReport`):

- The `Content-Disposition` name is reduced to a safe file name (no folders, no unsafe characters); a name that starts with a dot gets a leading `_` (`.csv` → `_.csv`).
- An existing file is never overwritten: a taken name is saved as `name (1).ext`, `name (2).ext`, and so on.
- `Save-InforcerReportOutput -FileName` writes your name directly; the server's name is not used.
- On Windows the file is marked as downloaded from the internet, so Office opens it in Protected View.
- A `401` on v1 renews the token once; a `429` is not retried. Errors use ErrorId `DownloadFailed_<status>`. A redirect is refused (see [Redirects](#redirects)).

</details>

---

## Schemas

The schemas below are the beta shapes, which are also the property names the module outputs. On a client-credentials login v1 responses are mapped to these names ([mapping table](#how-v1-fields-map-to-the-modules-names)); properties without a v1 source are absent and v1-only properties are added. The raw v1 schemas are in [`openapi-snapshot-v1.json`](./openapi-snapshot-v1.json).

### BaselineGroup

<details>
<summary>Show details</summary>

Represents a baseline configuration group used for alignment scoring.

| Property | Type | Description |
|----------|------|-------------|
| id | string (guid) | Unique identifier for the baseline group. |
| name | string | Name of the baseline group. |
| baselineClientTenantId | integer | Unique identifier for the baseline tenant (owner). |
| baselineTenantFriendlyName | string | Display name of the baseline tenant. |
| baselineTenantDnsName | string | DNS name of the baseline tenant (e.g., `contoso.onmicrosoft.com`). |
| baselineMsTenantId | string (guid) | Microsoft tenant ID (Azure AD tenant ID) for the baseline tenant. |
| alignedThreshold | number | Score threshold for "aligned" status (e.g., 80 = 80% aligned). |
| semiAlignedThreshold | number | Score threshold for "semi-aligned" status (e.g., 60 = 60% aligned). |
| members | [BaselineMember](#baselinemember)[] | Tenants that are members of this baseline group. |
| mode | string | Baseline mode: `include` or `exclude`. |
| autoAddNewPolicies | boolean | Whether new policies are automatically added to the baseline. |
| isComplete | boolean | Whether this is a full baseline (`true`) or partial baseline (`false`). |
| isShared | boolean | Whether this baseline is shared with other organizations. |
| items | [IncludedBaselineItem](#includedbaselineitem)[] | Policy items explicitly configured for this baseline. `null` when using automatic inclusion rules. |

</details>

---

### BaselineMember

<details>
<summary>Show details</summary>

Represents a tenant that is a member of a baseline group.

| Property | Type | Description |
|----------|------|-------------|
| clientTenantId | integer | Unique identifier for the tenant. |
| tenantFriendlyName | string | Display name of the tenant. |
| tenantDnsName | string | DNS name of the tenant. |
| msTenantId | string (guid) | Microsoft tenant ID for the tenant. |

</details>

---

### IncludedBaselineItem

<details>
<summary>Show details</summary>

Represents an item explicitly included in a custom baseline. Can reference a specific policy, nested baseline, or category-based item.

| Property | Type | Description |
|----------|------|-------------|
| policySnapshotId | string (guid) | Policy snapshot ID included in the baseline. |
| childCustomBaselineId | string (guid) | Child baseline ID if this is a nested baseline item. |
| policyCategoryProduct | string | Product category (e.g., `Intune`, `Entra`, `Defender`) for category-based items. |
| policyCategoryPrimaryGroup | string | Primary group category (e.g., `Settings`, `Exchange`, `Windows`). Requires `policyCategoryProduct`. |
| policyCategorySecondaryGroup | string | Secondary group category (e.g., `Custom Indicators`, `Sensitivity Labels`, `Compliance Policies`). Requires `policyCategoryProduct` and `policyCategoryPrimaryGroup`. |
| alignAssignments | boolean | Whether policy assignments for this item should be aligned. |

</details>

---

### AlignmentScore

<details>
<summary>Show details</summary>

Represents the alignment score for a tenant against a baseline.

| Property | Type | Description |
|----------|------|-------------|
| tenantId | integer | Unique identifier for the tenant. |
| tenantFriendlyName | string | Display name of the tenant. |
| score | number | Alignment score (0-100). |
| baselineGroupId | string (guid) | ID of the baseline being compared against. |
| baselineGroupName | string | Name of the baseline being compared against. |
| lastComparisonDateTime | string (date-time) | Timestamp of the last alignment comparison. |

</details>

---

### Tenant

<details>
<summary>Show details</summary>

Represents a tenant in the inforcer system.

| Property | Type | Description |
|----------|------|-------------|
| clientTenantId | integer | Unique identifier for the tenant in inforcer. |
| tenantFriendlyName | string | Display name of the tenant. |
| tenantDnsName | string | DNS name of the tenant (e.g., `contoso.onmicrosoft.com`). |
| msTenantId | string (guid) | Microsoft tenant ID (Azure AD tenant ID). |
| secureScore | number | Microsoft Secure Score for the tenant. |
| isBaseline | boolean | Whether this tenant is configured as a baseline tenant. |
| lastBackupTimestamp | string (date-time) | Timestamp of the last policy backup. |
| recentChanges | integer | Number of recent policy changes detected. |
| policyDiff | string | Text report of added, removed, and changed policies. |
| tags | [TenantTag](#tenanttag)[] | Tags associated with the tenant. |
| alignmentSummaries | [AlignmentSummary](#alignmentsummary)[] | Alignment summaries for the tenant. |
| licenses | [TenantLicense](#tenantlicense)[] | Licenses associated with the tenant. |

</details>

---

### TenantTag

Represents a tag associated with a tenant.

| Property | Type | Description |
|----------|------|-------------|
| id | string (guid) | Unique identifier for the tag. |
| name | string | Name of the tag. |
| description | string | Description of the tag. |

---

### AlignmentSummary

<details>
<summary>Show details</summary>

Summary of alignment status for a tenant against a baseline.

| Property | Type | Description |
|----------|------|-------------|
| alignedBaselineTenantId | integer | ID of the baseline tenant. |
| alignedBaselineId | string (guid) | ID of the aligned baseline. |
| alignedBaselineName | string | Name of the aligned baseline. |
| alignmentScore | number | Current alignment score (0-100). |
| alignedThreshold | number | Threshold for "aligned" status. |
| semiAlignedThreshold | number | Threshold for "semi-aligned" status. |
| lastAlignmentDateTime | string (date-time) | Timestamp of the last alignment calculation. |

</details>

---

### TenantLicense

Represents a license associated with a tenant.

| Property | Type | Description |
|----------|------|-------------|
| sku | string | SKU identifier of the license (e.g., `PREMIUM`, `INTUNE`). |

---

### Subscription

<details>
<summary>Show details</summary>

One element of `subscriptions` from `GET /v1/tenants/{msTenantId}/subscriptions` (v1 only). Every property is always present.

| Property | Type | Description |
|----------|------|-------------|
| skuId | string (uuid) | The SKU's id, as `-AddLicense` and `assignLicenses` take it. |
| sku | string, nullable | The part number, such as `SPB`. |
| name | string, nullable | The display name; `null` when there is no known one. |
| capabilityStatus | string | `enabled`, `warning` (grace period after it lapsed), `suspended`, `deleted`, `lockedOut` or `unknown`. camelCase, unlike `capabilityStatus` on a user's licence, which is Microsoft's value as is. |
| appliesTo | string | `user`, `company` (the whole tenant) or `unknown`. |
| units | object | Seats: `enabled` (paid for), `consumed` (assigned), `available` (enabled minus consumed, never below zero), `suspended`, `warning`, `lockedOut`. |

</details>

---

### Policy

<details>
<summary>Show details</summary>

Represents a policy associated with a tenant.

| Property | Type | Description |
|----------|------|-------------|
| id | string | Unique identifier for the policy. |
| policyTypeId | integer | Numeric ID of the policy type. |
| name | string | Internal name of the policy. |
| displayName | string | Display name of the policy. |
| friendlyName | string | User-friendly name of the policy. |
| description | string | Description of the policy. |
| readOnly | boolean | Whether the policy is read-only (cannot be modified). |
| product | string | Product category (e.g., `Microsoft 365`, `Intune`, `Entra`). |
| primaryGroup | string | Primary grouping for categorization. |
| secondaryGroup | string | Secondary grouping for categorization. |
| platform | string | Platform the policy applies to (e.g., `Azure AD`, `Exchange`, `Windows`). |
| policyCategoryId | integer | ID of the policy category. |
| tags | [PolicyTag](#policytag)[] | Tags associated with the policy. |
| policyData | object | Full policy configuration data (structure varies by policy type). |

> **Note**: The PowerShell module normalizes policy names to `PolicyName` for consistency across different policy types.

> **Policy type name**: v1 sends `policyTypeName` (mapped to `inforcerPolicyTypeName`); the beta list currently sends no type name. `Export-InforcerTenantDocumentation` then fills its "Profile type" column from `policyTypeId`, using names the inforcer API returned for that id; ids without a known name stay blank. Since 2026-11-05 v1 `/policies` and `alignmentDetails` use the same name per id; `alignmentDetails` keeps the older label in `policyTypeFriendlyName`.

</details>

---

### PolicyTag

Represents a tag associated with a policy.

| Property | Type | Description |
|----------|------|-------------|
| id | string (guid) | Unique identifier for the tag. |
| name | string | Name of the tag. |
| description | string | Description of the tag. |

---

### EventType

Represents a type of audit event.

| Property | Type | Description |
|----------|------|-------------|
| name | string | Name of the event type (e.g., `authentication`, `failedAuthentication`, `policyChange`). |

---

### AuditEvent

<details>
<summary>Show details</summary>

Represents an entry in the activity log.

| Property | Type | Description |
|----------|------|-------------|
| id | string (guid) | Unique identifier for the event. |
| correlationId | string (guid) | Correlation ID for grouping related events. |
| clientId | integer | Client ID associated with the event. |
| relType | string | Related entity type (e.g., `tenant`, `policy`). |
| relId | string | Related entity ID. |
| eventType | string | Type of event (see [EventType](#eventtype)). |
| message | string | Human-readable event message. |
| code | string | Event code for programmatic handling. |
| user | string | User who triggered the event. |
| timestamp | string (date-time) | When the event occurred. |
| metadata | object | Additional event-specific data (flattened to top-level properties in PowerShell output). |

**Flattened metadata properties** (when present):

| Property | Type | Description |
|----------|------|-------------|
| ClientIpv4 | string | Client IPv4 address. |
| ClientIpv6 | string | Client IPv6 address. |
| UserName | string | Username associated with the event. |
| UserDisplayName | string | Display name of the user. |

</details>

---

### UserSummary

<details>
<summary>Show details</summary>

Returned by the list/search users endpoint. Contains key user properties and counts.

| Property | Type | Description |
|----------|------|-------------|
| id | string (GUID) | The user ID. |
| displayName | string | Display name. |
| userPrincipalName | string | User principal name (UPN). |
| userType | string | User type (e.g. Member, Guest). |
| jobTitle | string | Job title. |
| department | string | Department. |
| groups | integer | Number of groups the user is a member of. |
| roles | integer | Number of roles assigned. |
| assignedLicenses | array\<[UserLicense](#userlicense)\> | Assigned licenses. |
| isGlobalAdmin | boolean | Whether the user is a global administrator. |
| isAccountEnabled | boolean | Whether the account is enabled. |
| isMfaRegistered | boolean | Whether the user is registered for MFA. |
| isMfaCapable | boolean | Whether the user is capable of MFA. |

**PascalCase aliases**: Id, DisplayName, UserPrincipalName, UserType, JobTitle, Department, Groups, Roles, AssignedLicenses, IsGlobalAdmin, IsAccountEnabled, IsMfaRegistered, IsMfaCapable

</details>

---

### User

<details>
<summary>Show details</summary>

Returned by the get-user-by-ID endpoint. Includes all UserSummary fields plus detailed profile, on-premises, group/role/device memberships, risk, and license information.

| Property | Type | Description |
|----------|------|-------------|
| id | string (GUID) | The user ID. |
| displayName | string | Display name. |
| givenName | string | First name. |
| surname | string | Last name. |
| userPrincipalName | string | UPN. |
| userType | string | User type. |
| jobTitle | string | Job title. |
| department | string | Department. |
| mail | string | Email address. |
| mobilePhone | string | Mobile phone number. |
| businessPhones | array\<string\> | Business phone numbers. |
| officeLocation | string | Office location. |
| streetAddress | string | Street address. |
| city | string | City. |
| state | string | State/province. |
| postalCode | string | Postal code. |
| country | string | Country. |
| preferredLanguage | string | Preferred language. |
| accountEnabled | boolean | Whether the account is enabled. |
| usageLocation | string | Usage location (ISO country code). |
| createdDateTime | datetime | Account creation time. |
| lastPasswordChangeDateTime | datetime | Last password change. |
| lastSignInDateTime | datetime | Last sign-in time. |
| companyName | string | Company name. |
| employeeId | string | Employee ID. |
| employeeType | string | Employee type. |
| employeeHireDate | datetime | Hire date. |
| mailNickname | string | Mail alias. |
| onPremisesSyncEnabled | boolean | Whether synced from on-premises AD. |
| manager | object | Manager reference (`{ id: GUID }`). |
| groups | array\<object\> | Group memberships (id, displayName, description, groupTypes). |
| roles | array\<object\> | Directory role assignments (id, displayName, roleTemplateId). |
| devices | array\<object\> | Registered devices (id, displayName, OS, compliance, etc.). |
| appRoleAssignments | array\<object\> | App role assignments. |
| assignedLicenses | array\<[UserLicense](#userlicense)\> | Assigned licenses. |
| isGlobalAdmin | boolean | Whether global administrator. |
| isCloudOnly | boolean | Cloud-only account. |
| isHybrid | boolean | Hybrid (synced) account. |
| isMfaRegistered | boolean | MFA registered. |
| isMfaCapable | boolean | MFA capable. |
| isAllDevicesCompliant | boolean | All devices compliant. |
| riskState | string | Identity risk state. |
| riskDetail | string | Risk detail. |
| riskLevel | string | Risk level. |

**PascalCase aliases**: All properties above are aliased to PascalCase. Nested objects (groups, roles, devices, appRoleAssignments, manager) are left as-is.

</details>

---

### UserLicense

<details>
<summary>Show details</summary>

License assignment on a user, used in both UserSummary and User schemas.

| Property | Type | Description |
|----------|------|-------------|
| sku | string | SKU part number (e.g. `SPB`, `EXCHANGESTANDARD`). |
| skuId | string (GUID) | SKU unique identifier. |
| name | string | Display-friendly SKU name (may be null). |
| capabilityStatus | string | Capability status (e.g. Enabled). |
| isExpired | boolean | Whether the license is expired. |
| isCancelled | boolean | Whether the license is cancelled. |
| state | string | License assignment state. |

</details>

### CreatedUser

Returned by `POST /v1/tenants/{msTenantId}/users`. `New-InforcerUser` adds `TenantId`, `displayName` and `userPrincipalName` (from the request) so the result can be piped to `Set-InforcerUser`.

| Property | Type | Description |
|----------|------|-------------|
| id | string (uuid) | The new user's Microsoft Entra object id. |

### UserUpdate

<details>
<summary>Show details</summary>

The profile fields of `PATCH /v1/tenants/{msTenantId}/users/{userId}` (and of the create body). All optional and nullable unless noted; `null` clears a field. `displayName`, `mailNickname`, `userPrincipalName`, `mail`, `userType` and `accountEnabled` cannot be cleared. Unknown properties are rejected.

| Property | Type | Limits / notes |
|----------|------|----------------|
| accountEnabled | boolean | `false` blocks sign-in; existing sessions last until their tokens expire. |
| displayName | string | 1-256 characters. |
| mailNickname | string | 1-64 characters. The mail alias. |
| userPrincipalName | string | The sign-in name. |
| givenName, surname | string | 1-64 characters. |
| jobTitle | string | 1-128 characters. |
| department | string | 1-64 characters. |
| officeLocation, city, state, country | string | 1-128 characters. |
| streetAddress | string | 1-1024 characters. |
| postalCode | string | 1-40 characters. |
| mobilePhone, preferredLanguage, companyName, employeeType | string | 1-64 characters. |
| usageLocation | string | Two letters (ISO 3166), such as `GB`. |
| employeeId | string | 1-16 characters. |
| mail | string (email) | |
| businessPhones | string[] | At most one number. |
| otherMails | string[] (email) | |
| managerId | string (uuid) | The manager's object id; `null` removes the manager. |
| userType | string | `Member` or `Guest`. A new user is a `Member` when it is left out. |

</details>

### PasswordReset

The body of `POST /v1/tenants/{msTenantId}/users/{userId}/password`.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| password | string | Yes | The new password; it must meet the tenant's password policy. A blank password is a `400`. |
| forceChangePasswordNextSignIn | boolean | Yes | Whether the user must change the password when they next sign in. `Set-InforcerUser` sends `true` unless you pass `-ForceChangePasswordNextSignIn $false`. |

### UserLicenseAssignment

The body of `POST /v1/tenants/{msTenantId}/users/{userId}/assignLicenses`. Send at least one licence.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| addSkuIds | string[] (uuid) | No | The `skuId`s to give the user, as in `assignedLicenses`. |
| removeSkuIds | string[] (uuid) | No | The `skuId`s to take from the user. |

### UserGroupsChange

The body of `POST /v1/tenants/{msTenantId}/users/{userId}/groups`. At least one group in all, and a group in only one of the lists.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| add | string[] (uuid) | No | Object ids of the groups to add the user to, at most 20. A repeated id is ignored. |
| remove | string[] (uuid) | No | Object ids of the groups to remove the user from, at most 20. A repeated id is ignored. |

### GroupMembersChange

The body of `POST /v1/tenants/{msTenantId}/groups/{groupId}/members`. At least one user in all, and a user in only one of the lists.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| add | string[] (uuid) | No | Object ids of the users to add, at most 20. A repeated id is ignored. |
| remove | string[] (uuid) | No | Object ids of the users to remove, at most 20. A repeated id is ignored; an id that is not a user in the tenant is refused. |

### TenantUserOffboarding

<details>
<summary>Show details</summary>

The answer of `GET /v1/tenants/{msTenantId}/users/{userId}/offboardings/{offboardingId}`.

| Property | Type | Description |
|----------|------|-------------|
| offboardingId | string (uuid) | The offboarding's id. |
| status | string | `queued`, `running`, `succeeded`, `completedWithErrors` or `failed`; more may be added. |
| requestedAt | string (date-time) | When it was requested. |
| completedAt | string (date-time), nullable | When it finished; `null` while queued or running. |
| error | object, nullable | Why it failed, as in [MailboxAction](#mailboxaction); `NotStarted` when it failed before any step existed. |
| steps | object[] | The steps in the order they run (`step`, `status` `pending`/`running`/`succeeded`/`failed`, `completedAt`, `error`); empty until it starts. Steps so far: `revokeSessions`, `blockSignIn`, `hideFromAddressList`, `setAutoReply`, `removeForwarding`, `removeInboxRules`, `convertToShared`, `assignDelegates`, `removeLicenses`, `revokeCreatedSharingLinks`; more may be added. A failed step's error code is `StepFailed`, `NotStarted` or `NotRecorded`. |

</details>

### SharePointSite

<details>
<summary>Show details</summary>

A SharePoint site or OneDrive, from `GET /v1/tenants/{msTenantId}/sharePoint/sites` (in `sites`). `Get-InforcerSharePointSite` returns it as is (PSTypeName `InforcerCommunity.SharePointSite`). Counts are `null` until inforcer has counted the site; admin-centre details are `null` until read.

| Property | Type | Description |
|----------|------|-------------|
| id | string (uuid) | inforcer's id for the site. |
| sharePointSiteId | string | Microsoft Graph's site id: host name, site collection id and web id joined by commas. |
| url | string | The site's URL. |
| title | string, nullable | The site's title. |
| siteType | string, nullable | `team`, `communication`, `onedrive` or `other`, from its template; a subsite has its site collection's; more may be added. |
| subsite | boolean | A subsite of a site collection; its storage, quota and last activity are `null`. |
| hubSite | boolean, nullable | A SharePoint hub site; `null` for a OneDrive. |
| teamsConnected | boolean, nullable | Its Microsoft 365 group is a team in Teams. |
| createdAt | string (date-time), nullable | When Microsoft created it. |
| lastActivityAt | string (date-time), nullable | Last activity of the site collection, as the admin centre reports it. |
| storageUsedBytes | integer, nullable | Storage the site collection uses. |
| storageQuotaBytes | integer, nullable | Storage the site collection may use. |
| externalSharing | boolean, nullable | The site collection allows sharing outside the organisation. |
| exceptionCount | integer, nullable | Items whose permissions break inheritance. |
| linkCount | integer, nullable | Sharing links on items and library roots. |
| anyoneLinkCount | integer, nullable | Of `linkCount`, the links anyone with the link can use. |
| guestCount | integer, nullable | Guests with access to any item or library root. |
| usersWithAccessCount | integer, nullable | People (members and guests) who can reach anything in the site, counted once. |
| lastScannedAt | string (date-time), nullable | When inforcer last scanned the site. |

</details>

### PolicySnapshot

<details>
<summary>Show details</summary>

A policy snapshot, from `POST /v1/policySnapshots/search` (in `policySnapshots`). `Get-InforcerPolicySnapshot` returns it as is (PSTypeName `InforcerCommunity.PolicySnapshot`).

| Property | Type | Description |
|----------|------|-------------|
| id | string (uuid) | inforcer's id for the snapshot. |
| msTenantId | string (uuid) | The tenant. |
| policyId | string | The policy's id in Microsoft 365. |
| name | string | The policy's name. |
| friendlyName | string, nullable | inforcer's friendly name for the policy. |
| policyTypeName | string, nullable | inforcer's name for the policy type, such as `Conditional Access Policy`; `null` when not recognised. |
| product | string, nullable | The product of the policy's category, such as `Intune` or `Entra`. |
| primaryGroup | string, nullable | The category's primary group, such as `Windows`. |
| secondaryGroup | string, nullable | The category's secondary group, such as `Settings Catalog`. |
| platform | string, nullable | The category's platform. |
| operatingSystem | string, nullable | The category's operating system, such as `Windows 10`. |
| lastChangedTimestamp | string (date-time), nullable | When inforcer last saw the policy change. |
| lastVerifiedTimestamp | string (date-time) | When inforcer last confirmed the snapshot matches the tenant. |
| tags | object[] | The policy's own tags ([PolicyTag](#policytag)), ordered by name. |
| baselineTags | object[] | Tags the policy takes from its tenant's baselines: `baselineId`, `name`, `description` (nullable), ordered by name. |
| policy | object | Only with `Get-InforcerPolicySnapshot -IncludePolicyData`: the policy JSON from `POST /v1/policySnapshots/policyData`, without assignments; `null` for a snapshot named in the warning. |
| baselines | object[] | The client's baselines the policy belongs to: `id`, `name`, `alignAssignments` (whether member tenants are also compared on assignments), ordered by name. |

</details>

### TdrThreat

<details>
<summary>Show details</summary>

A threat, from `POST /v1/tdr/threats/search` (in `threats`) or `GET /v1/tdr/threats/{threatId}` (which adds `summary` and `iocs`). `Get-InforcerTdrThreat` returns it as is (PSTypeName `InforcerCommunity.TdrThreat`).

| Property | Type | Description |
|----------|------|-------------|
| id | string (uuid) | The threat's id. |
| msTenantId | string (uuid) | The tenant. |
| subjectKind | string | `user`, `servicePrincipal`, `device` or `tenant`; more may be added. |
| userPrincipalName | string | The account the threat is about; a service principal is `ServicePrincipal_` plus its application id. |
| userDisplayName | string, nullable | The principal's display name. |
| userId | string, nullable | The user's Entra object id, or a spawned service principal threat's application id; `null` for other subjects. |
| status | string | `open`, `triaging`, `remediating`, `pendingReview` or `closed`; more may be added. |
| verdict | string, nullable | Why it was closed: `remediated`, `falsePositive`, `acceptedRisk`, `merged` or `benign` (Microsoft classified every alert on the threat benign); more may be added; `null` while open. |
| severity | string | `info`, `medium`, `high` or `critical`; more may be added. |
| classification | string | `suspiciousActivity` or `potentialCompromise`; more may be added. |
| openedAt | string (date-time) | When it was opened. |
| closedAt | string (date-time), nullable | When it was closed. |
| mergedIntoThreatId | string (uuid), nullable | The threat it was merged into, when the verdict is `merged`. |
| simulated | boolean | Raised by a threat simulation, not real activity. |
| raisedViaBackfill | boolean | Raised from historical activity replayed at onboarding. |
| subjectDeviceName | string, nullable | A device subject's own device, else the most recently linked device. |
| linkedDevices | object[] | Microsoft Defender for Endpoint devices the threat involves: those its indicators came from (except shared devices) and those whose own threat was merged or linked into it: `mdeDeviceId`, `deviceName` (nullable), `linkedAt` (when the threat first involved the device), `sourceThreatId` (null for a device named only by the threat's indicators). |
| devicesAffected | integer | The distinct devices involved. |
| summary | string, nullable | By id only: the AI-written summary, in Markdown. |
| iocs | object[] | By id only: the indicators attached, each once, in the order attached: `iocId` (stable within the threat) and `indicatorId` (for the indicator routes; `null` when TDR can no longer name it). |

</details>

### TdrIndicator

<details>
<summary>Show details</summary>

An indicator (one detection), from `POST /v1/tdr/indicators/search` (in `indicators`) or `GET /v1/tdr/indicators/{indicatorId}`. `Get-InforcerTdrIndicator` returns it as is (PSTypeName `InforcerCommunity.TdrIndicator`).

| Property | Type | Description |
|----------|------|-------------|
| id | string | Opaque; use as given. Each version of a Microsoft Defender alert is its own indicator. |
| msTenantId | string (uuid) | The tenant. |
| alertType | string | The detection, such as `TorExitNode`. |
| severity | string | `info`, `medium`, `high` or `critical`; more may be added. |
| mitreStage | string, nullable | The MITRE ATT&CK tactic, such as `initialAccess`. |
| detectedAt | string (date-time), nullable | When TDR raised it. |
| eventTime | string (date-time), nullable | When the activity happened. |
| userPrincipalName | string, nullable | The account it concerns. |
| description | string, nullable | What the alert type means. |

</details>

### TdrLogEvent

<details>
<summary>Show details</summary>

A log event inforcer's threat detection and response collected from a tenant, from `POST /v1/tdr/logs/search` (in `events`). `Get-InforcerTdrLog` returns it unchanged. The fields every log shares are on the event; the rest are in the one object named after its `logType`, or in `signIn` for a `nonInteractiveSignIn`.

| Property | Type | Description |
|----------|------|-------------|
| id | string | The event's id within TDR; opaque. Not unique: a sign-in and its Microsoft 365 audit event share one, and so can several Microsoft 365 audit events. |
| logType | string | `signIn`, `nonInteractiveSignIn`, `servicePrincipalSignIn`, `directoryAudit` or `m365Audit`; more may be added. Names the object that holds the rest of the fields; a `nonInteractiveSignIn` keeps them in `signIn`. |
| msTenantId | string (uuid) | The tenant. |
| eventTime | string (date-time) | When the event happened. |
| simulated | boolean | Written by a threat simulation, not real activity. |
| result | string, nullable | `success` or `failure`; more may be added (`na` has been seen). |
| resultDetails | string, nullable | Why the event has its result, such as a sign-in error. |
| sourceEventId | string, nullable | The event's id in the Microsoft log it came from. |
| correlationId | string, nullable | The id Microsoft gives the events of one request or session. |
| ipAddress | string, nullable | The IP address the sign-in or operation came from. |
| country, region, city | string, nullable | Where the IP address is; `country` is an ISO 3166-1 alpha-2 code. |
| signIn | object | Only when `logType` is `signIn` (an interactive user sign-in) or `nonInteractiveSignIn` (one an app made on the user's behalf): `userPrincipalName`, `userId`, `userDisplayName`, `appId`, `appName`, `resourceName`, `interactive`, `userAgent`, `deviceOs`, `deviceCompliant`, `deviceManaged`, `conditionalAccessStatus`, `riskLevel`, `authenticationRequirement`. |
| servicePrincipalSignIn | object | Only when `logType` is `servicePrincipalSignIn`: `servicePrincipalId`, `servicePrincipalName`, `appId`, `appName`, `resourceName`, `credentialType`. |
| directoryAudit | object | Only when `logType` is `directoryAudit`: `operation` (such as `Add member to role`), `category`, `loggedByService`, `actor`, `actorType`, `actorDisplayName`, `actorAppId`, `targetName`, `targetType`. |
| m365Audit | object | Only when `logType` is `m365Audit`: `operation` (such as `New-InboxRule` or `FileDownloaded`), `workload`, `userPrincipalName`, `userId`, `targetName`, `appId`, `appName`, `userAgent`, `siteUrl`. |

</details>

### TdrAutoContainment

<details>
<summary>Show details</summary>

A tenant's auto-containment, from `GET` or `PATCH /v1/tenants/{msTenantId}/tdr/autoContainment`. `Get-InforcerTdrAutoContainment` and `Set-InforcerTdrAutoContainment` return it with `msTenantId` added in front (PSTypeName `InforcerCommunity.TdrAutoContainment`).

| Property | Type | Description |
|----------|------|-------------|
| enabled | boolean | Whether auto-containment is on. Always `false` when not configured. |
| configured | boolean | Whether it has been set up for the tenant. Read-only. |
| settings | object, nullable | What it may do; `null` when not configured: `severityThreshold` (the lowest severity it acts on; `critical` or `high` can be set, a lower one set elsewhere is returned as is), `allowedActions` (actions on users and apps: `blockUser`, `disableServicePrincipal`, `removeAppCredentials`, `removeMailRule`, `removePhishingEmail`, `removeRole`, `removeSiteAdmin`, `revokeAllSessions`, `revokeConsent`, named only in the `400` for an unknown one; empty means every action), `allowedDeviceActions` (empty means none), `allowedTargets` (user principal names, object ids or app ids, a trailing `*` as wildcard; empty means any account), `deniedTargets` (never acted on; wins over `allowedTargets`). |
| updatedAt | string (date-time), nullable | When it was last changed. Read-only. |
| updatedBy | string, nullable | The name of the user or API client that last changed it. Read-only. |

</details>

### TemporaryAccessPass

<details>
<summary>Show details</summary>

The answer of `POST /v1/tenants/{msTenantId}/users/{userId}/authenticationMethods/temporaryAccessPasses`. `Set-InforcerUser -TemporaryAccessPass` returns it with `userId` added.

| Property | Type | Description |
|----------|------|-------------|
| id | string | The pass's authentication method id, as the authentication methods list returns it. |
| temporaryAccessPass | string | The pass the user signs in with. Returned only here; it cannot be read again. |
| startDateTime | string (date-time), nullable | When the pass becomes usable. |
| lifetimeInMinutes | integer, nullable | How long the pass lasts from `startDateTime`. |
| usableOnce | boolean, nullable | Whether the pass can be used only once. |

</details>

### MailboxAction

<details>
<summary>Show details</summary>

The answer of `GET /v1/tenants/{msTenantId}/users/{userId}/mailbox/actions/{actionId}`. Every property is always present.

| Property | Type | Description |
|----------|------|-------------|
| actionId | string (uuid) | The action's id, from the `202` that queued it. |
| action | string | The change: `convertToShared`, `convertToUser`, `setAddressListVisibility`, `setAutoReply`, `setForwarding`, `grantPermission`, `removePermission`, `removeInboxRules`, `addToMailGroup`, `removeFromMailGroup`, `addEmailAddress`, `removeEmailAddress`, `setMailApps`, `setCalendarAccess`, `enableArchive`, `replaceEmailAddress`, `disableInboxRule` or `enableInboxRule`. A change asked for in inforcer can have a value the API cannot ask for, such as `replaceEmailAddress`, `disableInboxRule` and `enableInboxRule`. More may be added. |
| status | string | `queued` (waits for an earlier change to the same mailbox), `running`, `succeeded` (Exchange shows the change) or `failed`. |
| queuedBehind | string (uuid), nullable | While `queued`, the action it waits for, when the caller can read that one. |
| requestedAt | string (date-time) | When it was asked for. |
| completedAt | string (date-time), nullable | When it succeeded or failed; `null` before. |
| error | object, nullable | `{ code, message }` once it has failed, such as `WriteNotApplied` or `NotStarted`; otherwise `null`. |

</details>

### Mailbox

<details>
<summary>Show details</summary>

The answer of `GET /v1/tenants/{msTenantId}/users/{userId}/mailbox`. Every property is always present. `Get-InforcerUser -IncludeMailbox` adds `autoReply`, `permissions`, `unreadPermissions`, `calendarAccess`, `mailGroups` and `inboxRules` from the routes of the same names.

| Property | Type | Description |
|----------|------|-------------|
| displayName | string, nullable | The mailbox's name in Exchange. |
| type | string | `user`, `shared`, `room`, `equipment` or `other` (treat an unknown value as `other`). |
| emailAddresses | array | `{ address, primary }`, the main address first. |
| onPremisesSyncEnabled | boolean | The user is synced from on-premises Active Directory, so addresses and address list visibility are changed there. |
| hiddenFromAddressList | boolean | Hidden from the address lists (set with `addressListVisibility` and its `hidden`). |
| litigationHold | boolean | On litigation hold. |
| size | object, nullable | `{ usedBytes, itemCount, quotaBytes }` (`quotaBytes` `null` = unlimited); `null` when Exchange could not report it. |
| archive | object, nullable | `{ usedBytes }` of the online archive; `null` when there is none. |
| forwarding | object | `{ enabled, recipientUserId, recipientDisplayName, smtpAddress, keepCopy }`. Both targets can be `null` while `enabled` when the recipient is a contact or group. |
| mailApps | object, nullable | `{ outlookWeb, outlookDesktop, outlookMac, exchangeWebServices, imap, pop, outlookApp, otherMailApps }`, each `true` (allowed), `false` (blocked) or `null` (Exchange gives no value; for `exchangeWebServices` the organisation's setting applies). `null` when Exchange could not report them. A tenant-wide policy can still block an allowed app. |

An element of `permissions`: `{ permission, trusteeId, displayName, inherited }` (`trusteeId` `null` for a holder that is not a user, or one Exchange could not look up just now). An element of `calendarAccess`: `{ trusteeId, displayName, role }`. An element of `inboxRules`: `{ id, name, enabled, description, deletesMessages, hidden, deletable, forwardsExternally, recipients }`, where `recipients` are `{ kind (forward, forwardAsAttachment, redirect), address, displayName, external }`, `forwardsExternally` is `null` when a recipient could not be checked, and `enabled` is `null` for a rule that is not deletable. `autoReply`: `{ status, externalAudience, internalReplyMessage, externalReplyMessage, scheduledStartDateTime, scheduledEndDateTime, simplified }`.

</details>

### UserAuthenticationMethod

<details>
<summary>Show details</summary>

One element of `authenticationMethods` from `GET /v1/tenants/{msTenantId}/users/{userId}/authenticationMethods`. Every property is always present; the ones that do not apply to the type are `null`.

| Property | Type | Description |
|----------|------|-------------|
| id | string | The method's Microsoft Entra id. Usually a uuid, but not for every type (a passkey's id is not). The password and each phone type have the same id for every user. |
| type | string | `password`, `phone`, `email`, `microsoftAuthenticator`, `passkey`, `windowsHelloForBusiness`, `platformCredential`, `temporaryAccessPass`, `softwareOath`, `hardwareOath`, `qrCodePin`, `externalAuthentication` or `other`. More values may be added; treat an unknown value as `other`. |
| displayName | string \| null | The device or key name, for Microsoft Authenticator, passkeys, Windows Hello for Business, platform credentials and hardware OATH tokens. |
| createdDateTime | string (date-time) \| null | When the method was registered; for `password`, when it was last set. |
| deletable | boolean | Whether inforcer can delete the method. `false` for `password`, `externalAuthentication` and `other`. |
| phoneNumber | string \| null | For a `phone` method. |
| phoneType | string \| null | `mobile`, `alternateMobile` or `office`, for a `phone` method. |
| emailAddress | string \| null | For an `email` method. |

</details>

### TenantGroupSummary

<details>
<summary>Show details</summary>

Summary of an Entra ID group (returned from list endpoint).

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| id | string (GUID) | Yes | The group ID. |
| displayName | string | Yes | Display name of the group. |
| description | string | No | Description of the group. |
| mail | string | No | Email address of the group. |
| visibility | string | No | Visibility (e.g. Public, Private). |
| membershipRule | string | No | Dynamic membership rule; `null` for assigned groups. Filled on the list since inforcer fixed it (2026-11; verified live 2026-11-03: every `DynamicMembership` group carried its rule). |
| groupTypes | array\<string\> | Yes | Types of the group (e.g. Unified, DynamicMembership). |

**PSTypeName:** `InforcerCommunity.GroupSummary`

</details>

### TenantGroup

<details>
<summary>Show details</summary>

Full detail of an Entra ID group (returned from by-ID endpoint).

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| id | string (GUID) | Yes | The group ID. |
| displayName | string | Yes | Display name of the group. |
| description | string | No | Description of the group. |
| mail | string | No | Email address of the group. |
| mailNickname | string | No | Mail alias of the group. |
| visibility | string | No | Visibility (e.g. Public, Private). |
| membershipRule | string | No | Dynamic membership rule (null for static groups). |
| groupTypes | array\<string\> | Yes | Types of the group. |
| createdDateTime | string (datetime) | No | When the group was created. |
| mailEnabled | boolean | No | Whether mail is enabled. |
| onPremisesSyncEnabled | boolean | No | Whether synced from on-premises AD. Three states: `true` = synced, `false` = was synced but no longer, `null` = never synced (cloud-only). Not returned by the list endpoint at all. |
| members | array\<object\> | No | Group members (id, displayName, type). |

**PSTypeName:** `InforcerCommunity.Group`

</details>

### TenantRole

<details>
<summary>Show details</summary>

An Entra ID directory role definition.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| id | string (GUID) | Yes | The unique identifier of the role definition. |
| templateId | string (GUID) | No | The unique identifier of the role definition template. |
| displayName | string | Yes | Display name of the role definition. |
| description | string | Yes | Description of the role definition. |
| isBuiltIn | boolean | No | Whether the role is built-in. |
| isEnabled | boolean | No | Whether the role is enabled. |
| isPrivileged | boolean | No | Whether the role is privileged. |

**PSTypeName:** `InforcerCommunity.Role`

</details>

### TenantSecureScoreDetails

<details>
<summary>Show details</summary>

Top-level response object for `GET /beta/tenants/{tenantId}/secureScores`.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| currentScore | number | Yes | Current Microsoft Secure Score. |
| currentScorePercentage | number | No | Current score as a percentage of `maxScore`. |
| maxScore | number | Yes | Maximum possible Secure Score. |
| licensedUserCount | integer | No | Number of licensed users. |
| enabledServices | array\<string\> | No | Services enabled for this tenant (e.g. `AzureAD`, `Exchange`). |
| scores | array\<[TenantSecureScoreHistoryPoint](#tenantsecurescorehistorypoint)\> | No | Up to 90 days of daily score history. |
| controlProfiles | array\<[TenantSecureScoreControlProfile](#tenantsecurescorecontrolprofile)\> | No | Actionable control profiles with remediation guidance. |
| controlCategoryScores | array\<object\> | No | Per-category scores and history (e.g. Identity, Data, Device). |

**PSTypeName:** `InforcerCommunity.SecureScore`

</details>

### TenantSecureScoreHistoryPoint

<details>
<summary>Show details</summary>

Single daily score entry in the `scores` array of `TenantSecureScoreDetails`.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| createdDateTime | string (datetime) | Yes | Date the score was recorded (UTC). |
| currentScore | number | Yes | Score at this date. |
| currentScorePercentage | number | No | Score expressed as a percentage. |
| maxScore | number | Yes | Maximum possible score at this date. |

</details>

### TenantSecureScoreControlProfile

<details>
<summary>Show details</summary>

Actionable control profile in the `controlProfiles` array of `TenantSecureScoreDetails`.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| id | string | Yes | Control profile identifier. |
| title | string | Yes | Human-readable title. |
| controlCategory | string | No | Category (e.g. Identity, Data). |
| service | string | No | Associated service (e.g. Azure AD, Exchange). |
| currentScore | number | No | Current score for this control. |
| currentScorePercentage | number | No | Current score as a percentage. |
| maxScore | number | No | Maximum score for this control. |
| maxScorePercentage | number | No | Maximum score as a percentage. |
| scoreDifference | number | No | Gap between current and max score (higher = larger remediation opportunity). |
| scoreDifferencePercentage | number | No | Score difference as a percentage. |
| remediation | string | No | Recommended remediation steps (HTML). |
| remediationImpact | string | No | Impact description of the remediation. |
| actionUrl | string | No | URL to take the recommended action. |

**PSTypeName:** `InforcerCommunity.SecureScoreControlProfile`. Each item in `.ControlProfiles` on a `TenantSecureScoreDetails` gets this PSTypeName inserted so the default `Format-List` view renders `Title`, `ControlCategory`, `Service`, current/max score with potential gain, `RemediationImpact`, `ActionUrl`, `Id` — the full HTML `remediation` string stays accessible via `.remediation`.

</details>

### Assessment

<details>
<summary>Show details</summary>

An assessment from `GET /beta/assessments`.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| id | string | Yes | Assessment ID (alphanumeric, not a GUID). |
| name | string | Yes | Display name. |
| description | string | No | Description. |
| assessmentType | string | No | Type, e.g. `platform`, `custom`, `community`. |
| tags | string[] | No | Tags. |
| lastUpdated | string (date-time) | No | Last update. |
| created | string (date-time) | No | Creation time. |

**PSTypeName:** `InforcerCommunity.Assessment`

</details>

### AssessmentCheck

<details>
<summary>Show details</summary>

One item of `results` in an assessment run.

| Property | Type | Description |
|----------|------|-------------|
| id, key, name | string | Check identity and name. |
| category, subCategory | string | Grouping. |
| description, rationale, remediation, impact | string | Explanation and fix. |
| importance | string | Importance level. |
| findings | object | `{ compliant, status, message, scores: [{ objectId, objectName, score, passes[], violations[], warnings[] }] }`. `status` is `pass`, `fail`, `insufficientPermissions` or `error` (may be absent); `compliant` is `false` for unassessed checks too. |
| frameworks, tags, version, created, lastUpdated | various | Metadata. |

The module adds `Status` (`Pass`, `Fail`, `InsufficientPermissions`, `Error`), `ObjectsEvaluated`, `FindingsMessage` and `Scores`, and, for several tenants, `TenantName` and `TenantId`. **PSTypeName:** `InforcerCommunity.AssessmentCheck`

</details>

### ReportType

<details>
<summary>Show details</summary>

A catalog entry from `GET /beta/reports/types`. Field names verified against `api-uk.inforcer.com`.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| key | string | Yes | Stable identifier (e.g. `ActiveUserCount`, `CopilotAdoption`). Case-insensitive in requests. |
| name | string | No | Display name. |
| description | string | No | One-line description of what the report contains. |
| collatable | boolean | No | Whether the type can produce a single cross-tenant output when `collate: true` is passed. |
| supportedOutputFormats | string[] | No | Output formats accepted for this type at `POST /reports/runs`. Observed values: `csv`, `json`, `pdf`, `html`. |
| tags | string[] | No | Categorization tags (e.g. `Identity`, `Adoption`, `Security`). |
| requiredParameters | array\<object\> | No | Per-type parameters (e.g. `report-period`, `assessment-id`). Empty array `[]` for types that take no parameters. Each entry typically exposes `key`, `name`, `type`, and value/range constraints. |

**PSTypeName:** `InforcerCommunity.ReportType`. The module also exposes `OutputFormats` and `Parameters` as PascalCase back-compat aliases over `supportedOutputFormats` / `requiredParameters`.

</details>

### ReportRun

<details>
<summary>Show details</summary>

A run record from `GET /beta/reports/runs` (list) or `POST /beta/reports/runs` (create). **One run batches the full reports[] array submitted in the POST**, so the run carries plural `reportTypes` and `outputFormats` arrays — not singular fields. Field names verified against `api-uk.inforcer.com`.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| runId | string (GUID) | Yes | Unique run identifier. **POST response shape is `{ data: { runId: "<guid>" } }` — only the runId is returned at create time.** |
| status | string | Yes | One of `running`, `completed`, `completedWithErrors`, `failed`. |
| reportTypes | string[] | No | The report type keys batched into this run (case may differ from catalog — e.g. `activeusercount` instead of `ActiveUserCount`). |
| outputFormats | string[] | No | The output formats requested across the run's reports. |
| triggeredByType | string | No | `user` or `scheduled`. |
| triggeredBy | string | No | Identity that triggered the run. |
| createdAt | string (ISO 8601) | No | When the run was created. |
| startedAt | string (ISO 8601) | No | When processing began (typically the same instant as `createdAt`). |
| completedAt | string (ISO 8601) | No | When the run reached a terminal status. |
| outputCount | int | No | Number of outputs produced (0 is valid — e.g. no Copilot data, or no tenant-visible outputs). |
| failedTenants | object[] | No (v1 only) | The tenants the run left out: `tenantId` (v1 `msTenantId`), `reportType`, `reason` (`tenantInaccessible`, `permissionDenied`, `notAssessed`, `baselineNotFound`, `dataLoadFailed`, `renderFailed`, `collationFailed`, `other`; more may be added). Empty while running, and for a moment after the run finishes. `GET /v1/reports/runs/{reportRunId}/outputs` returns a list next to `outputs` for the same tenants as `outputs` (which also checks the tenant's licence); with `-Wait` or `-IncludeOutputs` the module takes that one. A tenant is listed when it misses an output in a requested format, or misses from the collated output. `Invoke-InforcerReport` turns each entry into a warning. |
| outputs | array\<[ReportOutput](#reportoutput)\> | No | Embedded when `-IncludeOutputs` / `-Wait` is used; absent from the raw list endpoint. |

**PSTypeName:** `InforcerCommunity.ReportRun`. `Id` is exposed as a PascalCase alias over `runId` for `-Id`-style pipeline binding.

</details>

### ReportOutput

<details>
<summary>Show details</summary>

An output record from `GET /beta/reports/runs/{runId}/outputs`. The actual bytes are fetched via the per-output download endpoint (see `Save-InforcerReportOutput`). Field names verified against `api-uk.inforcer.com`.

| Property | Type | Required | Description |
|----------|------|----------|-------------|
| id | string (GUID) | Yes | Output identifier (unique within the run). Aliased as `OutputId`. |
| reportType | string | Yes | Report type key for this output (e.g. `ActiveUserCount`). |
| tenantId | int | Yes | Numeric Client Tenant ID. Absent on collated cross-tenant outputs. |
| format | string | Yes | Output format (`csv`, `json`, `pdf`, `html`). Aliased as `OutputFormat`. |
| sizeBytes | int | Yes | Size in bytes. Aliased as `FileSize`. |

**Server does not return**: a `fileName`, `contentType`, or `createdAt` on the output record — the filename and MIME type come from the download endpoint's `Content-Disposition` and `Content-Type` headers respectively.

**Module-attached property**: `RunId` is attached client-side when needed for pipeline binding to `Save-InforcerReportOutput`.

**PSTypeName:** `InforcerCommunity.ReportOutput`

> **Empty-result caveat**: Some report types produce a 4-byte UTF-8 BOM CSV (`EF BB BF 0A`) when there's no data, while others omit the output entirely. The cmdlet does not try to disambiguate "report ran with empty result" from "report didn't run for this tenant"; callers should inspect `fileSize` and/or content.

</details>

---

## Microsoft Graph

Optional. With `-FetchGraphData`, `Export-InforcerTenantDocumentation` and `Compare-InforcerEnvironments` (and `Connect-Inforcer -FetchGraphData`, which signs in up front) call Microsoft Graph directly to turn IDs into names. This is not the inforcer API: it uses an interactive delegated sign-in (Microsoft.Graph.Authentication module, not installed automatically) for the tenant being documented, and an existing Graph session is reused only when its tenant and scopes match.

Delegated scopes requested, all read-only:

| Scope | Used for | Graph calls |
|-------|----------|-------------|
| `Directory.Read.All` | Group, user and other object names in assignments and Conditional Access; directory role names (built-in and custom); Conditional Access application names | `POST /v1.0/directoryObjects/getByIds` (up to 1000 IDs per request); `GET /v1.0/roleManagement/directory/roleDefinitions`; `GET /v1.0/servicePrincipals?$filter=appId in (...)` (15 app IDs per request; a built-in name map is used only for IDs Graph does not return) |
| `Policy.Read.All` | Named location names in Conditional Access | `GET /v1.0/identity/conditionalAccess/namedLocations` |
| `DeviceManagementConfiguration.Read.All` | Assignment filter and scope tag names; custom compliance rules (Compare only) | `GET /beta/deviceManagement/assignmentFilters`, `GET /beta/deviceManagement/roleScopeTags`, `GET /beta/deviceManagement/deviceCompliancePolicies('{id}')` |

Conditional Access lookups (groups, users, roles, named locations, applications) run for Export and Compare; compliance rules are fetched only by Compare.

Behaviour:

- `429`, `5xx` and network failures are retried (up to 3 attempts). `401` and `403` are not retried: a warning names the scope the call most likely lacks, and those names stay as raw IDs.
- Lists follow `@odata.nextLink` up to 10,000 items; a warning says when more were available.
- The name maps are built per tenant and per call, so one tenant's names never appear in another tenant's document.

---

## Response Wrapper (beta)

All beta API responses are wrapped in a standard envelope:

```json
{
  "success": true,
  "message": "optional message",
  "errors": [],
  "data": [ ... ]
}
```

| Property | Type | Description |
|----------|------|-------------|
| success | boolean | Whether the request succeeded. |
| message | string | Optional message about the response. |
| errors | string[] | Array of error messages (empty on success). |
| data | any | The response payload (array or object depending on endpoint). |

The PowerShell module automatically unwraps the `data` property, so cmdlets return the payload directly.

---

## Error Responses (beta)

v1 errors are `application/problem+json`, see [Errors](#errors).

### 401 Unauthorized

<details>
<summary>Show details</summary>

```json
{
  "success": false,
  "message": "Your credentials are invalid or you are not logged in",
  "errors": ["Please verify your credentials"]
}
```

**PowerShell**: Returns error "Your credentials are invalid. Please verify your API key."

</details>

---

### 403 Forbidden

<details>
<summary>Show details</summary>

```json
{
  "success": false,
  "message": "Client tenant verification failed",
  "errors": ["You do not have access to this resource"]
}
```

**PowerShell**: Returns error "You don't have permission to access this tenant or resource."

</details>

---

### 404 Not Found

<details>
<summary>Show details</summary>

```json
{
  "success": false,
  "message": "The resource 'derp' could not be found",
  "errors": ["Could not find the resource"]
}
```

**PowerShell**: Returns error "Tenant or resource not found."

</details>

---

### 500 Internal Server Error

<details>
<summary>Show details</summary>

```json
{
  "success": false,
  "message": "Something went wrong",
  "errors": ["Internal server error"]
}
```

**PowerShell**: Returns error with the API-provided message.

</details>

---

## See also

- **[CMDLET-REFERENCE.md](./CMDLET-REFERENCE.md)** — PowerShell cmdlet usage and examples.
- **[README.md](../README.md)** — Installation and quick start.
- **[CONTRIBUTING.md](../CONTRIBUTING.md)** — How to contribute.
