<#
.SYNOPSIS
    Compares the policy configuration of two tenants, baselines or baseline backups.

    Required API scope(s): Tenants.Read + Baselines.Read + tenants.policies.Read (API key);
    Tenants + Baselines + Policies (+ Align with a baseline) permission, and Backup & Restore + Intune
    Assignments when a side is a baseline (API client, unconfirmed).
.DESCRIPTION
    Compares what the policies of two sides configure, setting by setting, for every product. It does not matter
    what a policy is called or which policy holds a setting. With -OutputPath it writes one HTML page that works
    offline: per product and policy type every setting that differs, Conditional Access by topic, scripts side by
    side with the changed lines marked, settings that are set more than once, and deprecated settings. Everything on
    the page follows from fixed rules.

    The alignment score is the part of all compared settings that is the same on both sides.

    Either side can also be a baseline of your own or one shared with you (-SourceBaselineId without a tenant,
    API client only) or a backup saved by Get-InforcerBaselinePolicies. These come from inforcer's stored
    snapshots; a tenant on the other side is then read from snapshots too, so both sides have the same age and
    order. Snapshots hold no assignments.

    A tenant that is read live includes the users of its Conditional Access policies; baselines and backups do not.
    A policy type inforcer could not read on one side is left out on both, and the page says so. The page shows
    scripts in full, so also a password somebody left in one: share it with care.

    The two tenants are collected at the same time (the destination in a background runspace), so
    a comparison takes about as long as its slower side.

    For cross-account comparison, use Connect-Inforcer -PassThru to obtain session objects
    and pass them via -SourceSession / -DestinationSession. The two sessions may use different
    login types (API key and client credentials); each side uses its own session's API.
.PARAMETER SourceTenantId
    Source tenant identifier: numeric ID (API-key session only), Microsoft Tenant ID GUID, or friendly name.
    Can be omitted when -SourceBaselineId or -SourceBackupPath is specified.
.PARAMETER DestinationTenantId
    Destination tenant identifier: numeric ID (API-key session only), Microsoft Tenant ID GUID, or friendly name.
    Can be omitted when -DestinationBaselineId or -DestinationBackupPath is specified.
.PARAMETER SourceSession
    Session hashtable from Connect-Inforcer -PassThru. If omitted, uses the current session.
.PARAMETER DestinationSession
    Session hashtable from Connect-Inforcer -PassThru. If omitted, uses the current session.
.PARAMETER SourceBaselineId
    Baseline GUID or name. Without -SourceTenantId the baseline itself is compared, your own or a shared one
    (an API key reads its owner tenant instead). With -SourceTenantId, the comparison
    is scoped to only policies belonging to this baseline instead of all tenant policies.

    The destination is scoped to the same baseline unless -DestinationBaselineId says otherwise: its
    other policies are searched for the settings of the baseline, but what else they set does not count.
    If the destination tenant is not a member of the baseline it cannot be scoped, and the comparison
    falls back to its full policy set with a warning.
.PARAMETER DestinationBaselineId
    Baseline GUID or name. Without -DestinationTenantId the baseline itself is compared. With it, the comparison
    is scoped to only policies belonging to this baseline instead of all tenant policies. Defaults
    to -SourceBaselineId when that is given; pass it explicitly to compare across two baselines.
.PARAMETER SourceBackupPath
    Backup file from Get-InforcerBaselinePolicies -OutputPath to use as the source. Needs no session.
.PARAMETER DestinationBackupPath
    Backup file from Get-InforcerBaselinePolicies -OutputPath to use as the destination. Needs no session.
.PARAMETER IncludingAssignments
    Also show who each policy is assigned to. Assignments do not affect the alignment score. Groups are
    shown by ID unless -FetchGraphData is used.
.PARAMETER SettingsCatalogPath
    Path to a local settings.json file for Settings Catalog resolution. When omitted, the latest
    data is downloaded from the IntuneSettingsCatalogData GitHub repository and cached at
    ~/.inforcercommunity/data/settings.json. After 24 hours it checks for a newer release and
    downloads it; a download that is not a valid catalog, or is larger than 512 MB, never replaces
    the cached copy.
.PARAMETER FetchGraphData
    When specified, connects to Microsoft Graph to enrich comparison data beyond what the
    Inforcer API provides. Requires the Microsoft.Graph.Authentication module and interactive
    sign-in. If tenants are in different Azure AD tenants, you will be prompted for each.
    Requests the read scopes Directory.Read.All, Policy.Read.All and
    DeviceManagementConfiguration.Read.All; a call Graph refuses leaves those names as raw IDs
    with a warning.

    Graph supplementations:
    - Names of groups, users, roles, locations and apps, in assignments and Conditional Access. The same
      group has another ID in every tenant, so only with names can it count as the same
    - Assignment filter resolution (filter ID to filter details)
    - Rules and script of custom compliance policies, which the inforcer API does not return
.PARAMETER ExcludeOS
    Array of OS/platform or product names to exclude from the comparison. Matching is
    case-insensitive contains logic, applied to both the product name (Entra, Intune, Defender,
    Exchange, SharePoint) and the category key, which is where the OS actually lives
    (Windows, macOS, iOS/iPadOS, Android). Examples: 'macOS', 'iOS', 'Android', 'Windows'.
    Excluded platforms do not affect the alignment score.
.PARAMETER PolicyNameFilter
    Only include policies whose name contains this string (case-insensitive).
    Non-matching policies are excluded from both the report and the alignment score.
.PARAMETER Migration
    You are moving from the source to the destination, such as from an old baseline to a new one: the page
    also says what a Conditional Access change means and what to do.
.PARAMETER OutputPath
    Directory where the HTML report will be written. Omit it and no page is written: the
    comparison model is returned instead, so a caller can read the numbers without touching disk.
    There is no default - writing is always something you asked for.
.PARAMETER AgentFile
    File to write the setting-by-setting comparison to, as JSON for a script or AI agent; overwritten when it
    exists. Holds every policy that is compared: with a baseline on a side, the policies in it; a destination that
    only takes over the baseline of the source is in it whole. Every setting of the source is in one group: same,
    different, only in the source or not comparable. Script contents and values of more than 2000 characters are
    replaced by a hash, except lists in the Settings Catalog; the rules of a custom compliance
    policy are readable. The numbers are higher than on the page, which joins a setting for the device with the same
    one for the user, and leaves out what configures nothing, such as descriptions and unset values. Cannot be combined with -ExcludeOS or -PolicyNameFilter.
.PARAMETER Show
    Open the generated HTML in the default browser. Requires -OutputPath — there is nothing to
    open when no file is written.

    Defaults to ON in an interactive session and OFF on a CI runner (CI, TF_BUILD, GITHUB_ACTIONS
    and similar), so a human who asked for a report gets to look at it while a build agent does
    not try to launch a browser. Pass -Show to force it, -Show:$false to suppress it; an explicit
    value always wins over the detection.
.OUTPUTS
    The comparison model (hashtable) when -OutputPath is omitted, otherwise System.IO.FileInfo for
    the exported HTML report.
.EXAMPLE
    Connect-Inforcer -ApiKey $key
    Compare-InforcerEnvironments -SourceTenantId 'Contoso' -DestinationTenantId 'Fabrikam'

    Returns the comparison model. No file is written and no browser opens.
.EXAMPLE
    Compare-InforcerEnvironments -SourceTenantId 'Contoso' -DestinationTenantId 'Fabrikam' -OutputPath ./reports -Show

    Writes the HTML report to ./reports and opens it.
.EXAMPLE
    $src = Connect-Inforcer -ApiKey $key1 -Region uk -PassThru
    $dst = Connect-Inforcer -ApiKey $key2 -Region eu -PassThru
    Compare-InforcerEnvironments -SourceTenantId 'Contoso' -DestinationTenantId 'Fabrikam' -SourceSession $src -DestinationSession $dst
.EXAMPLE
    $src = Connect-Inforcer -ApiKey $key -Region uk -PassThru
    $dst = Connect-Inforcer -ClientId $clientId -ClientSecret $secret -Region uk -PassThru
    Compare-InforcerEnvironments -SourceTenantId 101 -DestinationTenantId '00000000-0000-0000-0000-000000000002' -SourceSession $src -DestinationSession $dst   # API key only for the numeric source id

    Mixed login types: the source uses the API-key (beta) API, the destination the client-credentials (v1) API.
.EXAMPLE
    Compare-InforcerEnvironments -SourceTenantId 'Contoso' -DestinationTenantId 'Fabrikam' -IncludingAssignments
.EXAMPLE
    Compare-InforcerEnvironments -SourceTenantId 'Contoso' -SourceBaselineId 'Tier 1 Foundations' -DestinationTenantId 'Fabrikam'
    # Compares the 'Tier 1 Foundations' baseline policies on both sides. Fabrikam is scoped to the
    # same baseline unless -DestinationBaselineId says otherwise.
.EXAMPLE
    Compare-InforcerEnvironments -SourceBaselineId 'Inforcer Blueprint Baseline - Tier 1 - Foundations' -DestinationTenantId 'Fabrikam'
    # Compares the baseline (auto-resolves owner tenant) against a specific tenant.
.EXAMPLE
    Compare-InforcerEnvironments -SourceTenantId 'Contoso' -SourceBaselineId 'Tier 1' -DestinationTenantId 'Fabrikam' -DestinationBaselineId 'Tier 2'
    # Compares two baselines from different tenants.
.EXAMPLE
    Compare-InforcerEnvironments -SourceBaselineId 'Old Baseline' -DestinationBaselineId 'New Baseline' -Migration -OutputPath ./reports

    Writes a page about moving from the old baseline to the new one.
.EXAMPLE
    Compare-InforcerEnvironments -SourceBackupPath ./backup/baseline-Old.json -DestinationBaselineId 'New Baseline' -AgentFile ./migration.json

    Compares a saved baseline with another baseline and writes the setting-by-setting result.
.LINK
    https://github.com/royklo/InforcerCommunity/blob/main/docs/CMDLET-REFERENCE.md#compare-inforcerenvironments
.LINK
    Connect-Inforcer
#>
function Compare-InforcerEnvironments {
[CmdletBinding()]
[OutputType([hashtable], [System.IO.FileInfo])]
param(
    [Parameter(Position = 0)]
    [object]$SourceTenantId,

    [Parameter(Position = 1)]
    [object]$DestinationTenantId,

    [Parameter(Mandatory = $false)]
    [hashtable]$SourceSession,

    [Parameter(Mandatory = $false)]
    [hashtable]$DestinationSession,

    [Parameter(Mandatory = $false)]
    [string]$SourceBaselineId,

    [Parameter(Mandatory = $false)]
    [string]$DestinationBaselineId,

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$SourceBackupPath,

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$DestinationBackupPath,

    [Parameter(Mandatory = $false)]
    [switch]$IncludingAssignments,

    [Parameter(Mandatory = $false)]
    [string]$SettingsCatalogPath,

    [Parameter(Mandatory = $false)]
    [switch]$FetchGraphData,

    [Parameter(Mandatory = $false)]
    [string[]]$ExcludeOS,

    [Parameter(Mandatory = $false)]
    [string]$PolicyNameFilter,

    [Parameter(Mandatory = $false)]
    [switch]$Migration,

    [Parameter(Mandatory = $false)]
    [string]$OutputPath,

    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$AgentFile,

    # Defaults ON for a human at a prompt, OFF on a CI runner. -Show / -Show:$false always wins.
    [Parameter(Mandatory = $false)]
    [switch]$Show = (Test-InforcerInteractiveHost)
)

# Session guard: every side needs its own or the current session, except a side read from a backup file
if ((($null -eq $SourceSession -and -not $SourceBackupPath) -or ($null -eq $DestinationSession -and -not $DestinationBackupPath)) -and -not (Test-InforcerSession)) {
    Write-Error -Message 'Not connected yet. Please run Connect-Inforcer first.' `
        -ErrorId 'NotConnected' -Category ConnectionError
    return
}
if (($SourceBackupPath -and ($SourceTenantId -or $SourceBaselineId)) -or ($DestinationBackupPath -and ($DestinationTenantId -or $DestinationBaselineId))) {
    Write-Error -Message 'A backup file is a whole side of the comparison: do not combine it with a tenant or baseline for the same side.' `
        -ErrorId 'BackupWithTenantOrBaseline' -Category InvalidArgument
    return
}

if ($AgentFile -and ($ExcludeOS -or $PolicyNameFilter)) {
    Write-Error -Message '-AgentFile holds every policy that is compared: leave out -ExcludeOS and -PolicyNameFilter.' -ErrorId 'AgentFileWithFilter' -Category InvalidArgument
    return
}
if ($AgentFile) { $null = Test-InforcerSafeOutputPath -Path (Split-Path -Parent $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($AgentFile)) }

# ── Resolve baseline owner when tenant ID is omitted ─────────────────────────
# When -SourceBaselineId is given without -SourceTenantId, resolve the baseline owner tenant
# automatically. Same for destination. Each side resolves in its own session, so the owner id
# fits that side's API (beta: numeric client tenant id, v1: Microsoft tenant id).
$baselineCache = $null  # fetched once per session, reused
foreach ($side in @(
    @{ Name = 'source';      TenantVar = 'SourceTenantId';      BaselineId = $SourceBaselineId;      Session = $SourceSession }
    @{ Name = 'destination'; TenantVar = 'DestinationTenantId'; BaselineId = $DestinationBaselineId; Session = $DestinationSession }
)) {
    if (-not [string]::IsNullOrWhiteSpace((Get-Variable -Name $side.TenantVar -ValueOnly)) -or
        [string]::IsNullOrWhiteSpace($side.BaselineId)) { continue }

    $sideSession = if ($null -ne $side.Session) { $side.Session } else { $script:InforcerSession }
    # An API client reads the baseline itself, which also works for shared baselines. Only the beta API needs the owner tenant.
    if ($sideSession.ApiVersion -eq 'v1') { continue }
    $savedSession = $script:InforcerSession
    $script:InforcerSession = $sideSession
    try {
        if ($null -eq $baselineCache -or -not [object]::ReferenceEquals($baselineCache.Session, $sideSession)) {
            $baselineCache = @{
                Session = $sideSession
                Data    = @(Invoke-InforcerApiRequest -Endpoint '/baselines' -Method GET -OutputType PowerShellObject -ObjectType Baseline)
            }
        }
        $resolvedGuid = Resolve-InforcerBaselineId -BaselineId $side.BaselineId -BaselineData $baselineCache.Data
    } finally {
        $script:InforcerSession = $savedSession
    }

    $ownerId = $null
    foreach ($bl in $baselineCache.Data) {
        if ($bl.id -eq $resolvedGuid) {
            $ownerId = if ($null -ne $bl.baselineClientTenantId) { $bl.baselineClientTenantId } else { $bl.baselineMsTenantId }
            Write-Verbose "Resolved $($side.Name) baseline owner tenant: $ownerId"
            break
        }
    }
    if ([string]::IsNullOrWhiteSpace($ownerId)) {
        Write-Error -Message "Could not resolve owner tenant for baseline '$($side.BaselineId)'." `
            -ErrorId 'BaselineOwnerNotFound' -Category InvalidArgument
        return
    }
    Set-Variable -Name $side.TenantVar -Value $ownerId
}

# Validate we have both tenant identifiers
if ([string]::IsNullOrWhiteSpace($SourceTenantId) -and -not $SourceBaselineId -and -not $SourceBackupPath) {
    Write-Error -Message 'Nothing to compare on the source side. Provide -SourceTenantId, -SourceBaselineId or -SourceBackupPath.' `
        -ErrorId 'MissingSourceTenant' -Category InvalidArgument
    return
}
if ([string]::IsNullOrWhiteSpace($DestinationTenantId) -and -not $DestinationBaselineId -and -not $DestinationBackupPath) {
    Write-Error -Message 'Nothing to compare on the destination side. Provide -DestinationTenantId, -DestinationBaselineId or -DestinationBackupPath.' `
        -ErrorId 'MissingDestTenant' -Category InvalidArgument
    return
}

# Warn that assignments are informational only
if ($IncludingAssignments) {
    Write-Warning 'Assignment data is informational only and does not affect the alignment score.'
}

# ── Load Settings Catalog for friendly name resolution ────────────────────────
$catalogParams = @{}
if (-not [string]::IsNullOrEmpty($SettingsCatalogPath)) { $catalogParams['Path'] = $SettingsCatalogPath }
Import-InforcerSettingsCatalog @catalogParams

# ── Stage 1: Collect data from both environments ─────────────────────────────
Write-Host 'Stage 1: Collecting environment data...' -ForegroundColor Cyan

$compDataParams = @{
    SourceTenantId      = $SourceTenantId
    DestinationTenantId = $DestinationTenantId
}
if ($null -ne $SourceSession)       { $compDataParams['SourceSession']      = $SourceSession }
if ($null -ne $DestinationSession)  { $compDataParams['DestinationSession'] = $DestinationSession }
if ($SourceBackupPath)      { $compDataParams['SourceBackupPath']      = $SourceBackupPath }
if ($DestinationBackupPath) { $compDataParams['DestinationBackupPath'] = $DestinationBackupPath }
if ($IncludingAssignments) { $compDataParams['IncludingAssignments'] = $true }
if ($FetchGraphData) { $compDataParams['FetchGraphData'] = $true }
if (-not [string]::IsNullOrWhiteSpace($SourceBaselineId))      { $compDataParams['SourceBaselineId']      = $SourceBaselineId }
if (-not [string]::IsNullOrWhiteSpace($DestinationBaselineId)) { $compDataParams['DestinationBaselineId'] = $DestinationBaselineId }

$compData = $null
try {
    $compData = Get-InforcerComparisonData @compDataParams
} catch {
    Write-Error -Message "Failed to collect comparison data: $($_.Exception.Message)" `
        -ErrorId 'DataCollectionFailed' -Category ConnectionError
    return
}

if ($null -eq $compData) {
    Write-Error -Message 'Get-InforcerComparisonData returned no data.' `
        -ErrorId 'DataCollectionFailed' -Category InvalidResult
    return
}

$sourceDisplay = $compData.SourceName
if ($compData.SourceBaselineName) { $sourceDisplay += " ($($compData.SourceBaselineName))" }
$destDisplay = $compData.DestinationName
if ($compData.DestinationBaselineName) { $destDisplay += " ($($compData.DestinationBaselineName))" }
Write-Host "  Source:      $sourceDisplay" -ForegroundColor Gray
Write-Host "  Destination: $destDisplay" -ForegroundColor Gray

# ── What is left out ──────────────────────────────────────────────────────────
$notes = [System.Collections.Generic.List[string]]::new(); $unread = [System.Collections.Generic.List[string]]::new()
$sides = @(@{ Doc = $compData.SourceDocData; Name = $compData.SourceName; Key = 'Source'; Other = 'Destination' }, @{ Doc = $compData.DestinationDocData; Name = $compData.DestinationName; Key = 'Destination'; Other = 'Source' })
foreach ($side in $sides) {
    if ($ExcludeOS) { $side.Doc.Policies = @($side.Doc.Policies | Where-Object { $p = $_; -not @($ExcludeOS | Where-Object { "$($p.product)`n$($p.primaryGroup) / $($p.secondaryGroup)".Contains($_, [System.StringComparison]::OrdinalIgnoreCase) }).Count }) }
    if ($PolicyNameFilter) { $side.Doc.Policies = @($side.Doc.Policies | Where-Object { (Get-InforcerFactPolicyName $_).Contains($PolicyNameFilter, [System.StringComparison]::OrdinalIgnoreCase) }) }
}
if ($ExcludeOS) { $notes.Add("Left out: everything for $($ExcludeOS -join ', ').") }
if ($PolicyNameFilter) { $notes.Add("Only policies with '$PolicyNameFilter' in their name are compared.") }
# A type that could not be read on one side says nothing: comparing it would show the other side's policies as extra.
foreach ($side in $sides) {
    $types = @($compData.NotRead[$side.Key]); if (-not $types.Count) { continue }
    $other = @($sides | Where-Object { $_.Key -eq $side.Other })[0].Doc
    $other.Policies = @($other.Policies | Where-Object { $_.inforcerPolicyTypeName -notin $types })
    $unread.Add("inforcer could not read these policy types in $($side.Name): $($types -join ', ')")
    $notes.Add("Not compared, because inforcer could not read it in $($side.Name): $($types -join ', ').")
}

# ── Stage 2: Compare ─────────────────────────────────────────────────────────
Write-Host 'Stage 2: Comparing every setting...' -ForegroundColor Cyan
$sourceLabel = $sourceDisplay; $destLabel = $destDisplay
if ($sourceLabel -eq $destLabel) { $sourceLabel += ' (source)'; $destLabel += ' (destination)' }
$assignments = if ($IncludingAssignments) {
    # Snapshots hold no assignments: $null says that they are unknown, which is not the same as not assigned.
    @{ Old = $(if (-not $compData.SourceDocData.ContainsKey('OldestSnapshot')) { $compData.SourceDocData.GraphMaps }); New = $(if (-not $compData.DestinationDocData.ContainsKey('OldestSnapshot')) { $compData.DestinationDocData.GraphMaps }) }
}
if ($assignments -and ($null -eq $assignments.Old -or $null -eq $assignments.New)) { $notes.Add('Baselines, backups and what inforcer saved of a tenant have no assignments, so those are not compared.') }
try {
    $comparison = Compare-InforcerPolicySettings -Source $compData.SourceDocData -Destination $compData.DestinationDocData -IncludeDetail
    $page = ConvertTo-InforcerComparisonPage -Comparison $comparison -SourceLabel $sourceLabel -DestinationLabel $destLabel -Assignments $assignments
} catch {
    Write-Error -Message "The comparison failed: $($_.Exception.Message)" -ErrorId 'ComparisonFailed' -Category InvalidResult
    return
}
if (-not $comparison.complete) {
    $reason = ($comparison.incompleteReasons -join '; ') -replace '\bthe old side\b', $sourceLabel.Replace('$', '$$') -replace '\bthe new side\b', $destLabel.Replace('$', '$$')
    Write-Warning "The comparison is INCOMPLETE: $reason"; $notes.Insert(0, "This comparison is incomplete. $reason.")
}
if ($comparison.detail.outOfScope) { $notes.Add("$destLabel has $($comparison.detail.outOfScope) more policies outside the baseline. They are searched for the settings of the baseline, but what else they set is left out.") }

if ($AgentFile) {
    try {
        $file = [ordered]@{}; foreach ($key in $comparison.Keys) { if ($key -ne 'detail') { $file[$key] = $comparison[$key] } }   # detail has script contents
        if ($unread.Count) { $file.complete = $false; $file.incompleteReasons = @(@($comparison.incompleteReasons) + $unread | Where-Object { $_ }) }
        ConvertTo-Json -InputObject $file -Depth 100 -Compress | Set-Content -LiteralPath $AgentFile -Encoding utf8 -ErrorAction Stop
    } catch {
        Write-Error -Message "The agent file was not written: $($_.Exception.Message)" -ErrorId 'AgentFileNotWritten' -Category WriteError
        return
    }
    $n = $comparison.counts
    Write-Host "  Agent file:  $AgentFile ($($n.settingsInOld) settings: $($n.same) same, $($n.different) different, $($n.onlyInOld) only in the source, $($n.notComparable) not comparable)" -ForegroundColor Gray
}

$n = $page.counts
Write-Host "  Alignment score: $(if ($null -eq $page.score) { 'nothing compared' } else { "$($page.score.ToString([cultureinfo]::InvariantCulture))%" })" -ForegroundColor Gray
Write-Host "  Settings:        $($n.s) the same, $($n.ch) different, $($n.o) only in the source, $($n.n) only in the destination" -ForegroundColor Gray

# ── No -OutputPath: hand back the model and touch nothing ─────────────────────
# Rendering and writing are opt-in: comparing two tenants is a question, not a request for a file.
if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    Write-Host "Done. Pass -OutputPath to write an HTML report." -ForegroundColor Cyan
    return ConvertTo-InforcerComparisonModel -Page $page -Data $compData -Assignments $assignments -Comparison $comparison -Notes $notes.ToArray() -Complete ($comparison.complete -and -not $unread.Count)
}

# ── Stage 3: Render HTML report ───────────────────────────────────────────────
Write-Host 'Stage 3: Rendering HTML report...' -ForegroundColor Cyan
$describe = {
    param($Doc, $Label)
    $count = @($Doc.Policies).Count; $age = if ($Doc.OldestSnapshot) { $a = $Doc.OldestSnapshot.ToString('yyyy-MM-dd'); $b = $Doc.NewestSnapshot.ToString('yyyy-MM-dd'); if ($a -eq $b) { ", as inforcer saved them on $a" } else { ", as inforcer saved them from $a to $b" } }
    "$($Label): $count $(if ($count -eq 1) { 'policy' } else { 'policies' })$age."
}
$htmlParams = @{
    Page = $page; SourceHeading = $sourceLabel; DestinationHeading = $destLabel; SourceLabel = $sourceLabel; DestinationLabel = $destLabel; Migration = $Migration; Notes = $notes.ToArray()
    Title = $(if ($Migration) { "From $sourceLabel to $destLabel" } else { "$sourceLabel and $destLabel compared" })
    Subtitle = "$(& $describe $compData.SourceDocData $sourceLabel) $(& $describe $compData.DestinationDocData $destLabel)"
}
$htmlContent = ConvertTo-InforcerComparisonPageHtml @htmlParams

# ── Write output file ─────────────────────────────────────────────────────────
if (-not (Test-Path -LiteralPath $OutputPath)) {
    [void](New-Item -ItemType Directory -Force -Path $OutputPath)
}

$timestamp  = (Get-Date).ToString('yyyy-MM-dd-HHmm')
# A file name has a maximum length: no part is longer than 40 characters.
$safe = { param($Names) @($Names | Where-Object { $_ } | ForEach-Object { $part = ($_ -replace '[^\w\-]', '-') -replace '-{2,}', '-'; if ($part.Length -gt 40) { $part.Substring(0, 40).TrimEnd('-') } else { $part } }) -join '-' }
$safeSrc = & $safe $compData.SourceName, $compData.SourceBaselineName; $safeDst = & $safe $compData.DestinationName, $compData.DestinationBaselineName
$fileName = "comparison-$safeSrc-vs-$safeDst-$timestamp.html"
$filePath   = Join-Path $OutputPath $fileName

Set-Content -LiteralPath $filePath -Value $htmlContent -Encoding UTF8

$fileInfo = Get-Item -LiteralPath $filePath
$sizeKb   = [math]::Round($fileInfo.Length / 1KB, 1)
Write-Host "  Exported: $filePath ($sizeKb KB)" -ForegroundColor Green

# -Show defaults to on interactively and off in CI (Test-InforcerInteractiveHost), so a human
# who asked for a report sees it while a build agent is never handed a browser to open.
if ($Show) {
    $fullPath = (Resolve-Path -LiteralPath $filePath).Path
    if ($IsMacOS) { Start-Process 'open' -ArgumentList $fullPath }
    elseif ($IsWindows) { Start-Process $fullPath }
    elseif ($IsLinux) { Start-Process 'xdg-open' -ArgumentList $fullPath }
}

Write-Host "Done. Comparison report generated for '$($compData.SourceName)' vs '$($compData.DestinationName)'." -ForegroundColor Cyan

$fileInfo
}
