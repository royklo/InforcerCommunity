<#
.SYNOPSIS
    Lists report runs from the Inforcer Reports API, with optional polling and outputs embedding.

    Required API scope(s): Reports.Read (API key); Reports permission (API client, unconfirmed).
.DESCRIPTION
    Works with both login types (API key: legacy API; client ID and secret: v1 API). The run
    objects have the same properties either way (v1 reportRunId is exposed as runId).

    GET /reports/runs returns the most recent runs (server-side cap: 500 items, 7-day window;
    query parameters are silently ignored at the time of writing — filter client-side).

    Two known characteristics worth calling out before relying on this endpoint:

      * Propagation lag: a newly-queued run does not appear in the list response for ~4 minutes.
        For freshly-queued work, use Invoke-InforcerReport (which polls the outputs endpoint
        directly) rather than -RunId here.
      * No filter support: server ignores ?status=, ?since=, ?limit=, etc. Filtering happens
        in this cmdlet.

    With an API client each run carries failedTenants: the tenants the run left out, each with
    tenantId, reportType and reason. It is empty while the run is running and can stay empty for a
    moment after it finishes.

    Polling and outputs embedding are opt-in: -Wait polls the outputs endpoint (which 404s
    until terminal, then 200s — bypasses the list-endpoint lag); -IncludeOutputs fetches
    /runs/{id}/outputs once per returned run and attaches the outputs array.
.PARAMETER RunId
    Filter to a single run by GUID. Combined with -Wait, polls that run until terminal.
.PARAMETER Wait
    Poll runs via GET /runs/{id}/outputs until terminal (200) or -TimeoutSeconds elapses.
    Requires -RunId. A 404 means "not ready yet" and, on v1, also "outside the API client's
    tenant scope", so an unreadable run polls until the timeout.
.PARAMETER IncludeOutputs
    For each returned run, fetch GET /runs/{id}/outputs and embed the array on .outputs. Adds
    one API call per run; use sparingly on large result sets.
.PARAMETER TimeoutSeconds
    Maximum total wait when -Wait is used. Default: 600.
.PARAMETER PollIntervalSeconds
    Initial poll interval (doubles up to a 15-second cap). Default: 2.
.PARAMETER Format
    Raw (default). Reserved.
.PARAMETER OutputType
    PowerShellObject (default) or JsonObject. JSON uses Depth 100.
.EXAMPLE
    Get-InforcerReportRun

    Lists every visible run (up to 500, last 7 days).
.EXAMPLE
    Get-InforcerReportRun -RunId 00000000-0000-0000-0000-000000000009

    Returns metadata for a single run (subject to the list-endpoint propagation lag).
.EXAMPLE
    Get-InforcerReportRun -RunId 00000000-0000-0000-0000-000000000009 -Wait

    Polls the run until terminal and returns its metadata with outputs embedded.
.EXAMPLE
    Get-InforcerReportRun -IncludeOutputs

    Returns every run with its outputs array embedded (1 extra API call per run).
.EXAMPLE
    Get-InforcerReportRun -RunId 00000000-0000-0000-0000-000000000009 -OutputType JsonObject

    Returns the run as a JSON string (depth 100) instead of objects.

.OUTPUTS
    PSObject or String
.LINK
    https://github.com/royklo/InforcerCommunity/blob/main/docs/CMDLET-REFERENCE.md#get-inforcerreportrun
.LINK
    Invoke-InforcerReport
.LINK
    Save-InforcerReportOutput
#>
function Get-InforcerReportRun {
[CmdletBinding()]
[OutputType([PSObject], [string])]
param(
    [Parameter(Mandatory = $false, Position = 0, ValueFromPipelineByPropertyName = $true)]
    [Alias('Id')]
    [guid]$RunId,

    [Parameter(Mandatory = $false)]
    [switch]$Wait,

    [Parameter(Mandatory = $false)]
    [switch]$IncludeOutputs,

    [Parameter(Mandatory = $false)]
    [ValidateRange(10, 3600)]
    [int]$TimeoutSeconds = 600,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 60)]
    [int]$PollIntervalSeconds = 2,

    [Parameter(Mandatory = $false)]
    [ValidateSet('Raw')]
    [string]$Format = 'Raw',

    [Parameter(Mandatory = $false)]
    [ValidateSet('PowerShellObject', 'JsonObject')]
    [string]$OutputType = 'PowerShellObject'
)

begin {
    $sessionOk = Test-InforcerSession
    if (-not $sessionOk) {
        Write-Error -Message 'Not connected yet. Please run Connect-Inforcer first.' `
            -ErrorId 'NotConnected' -Category ConnectionError
    }
    # Cache the list-endpoint response across process{} iterations so piping N RunIds is
    # one GET, not N GETs. Per-invocation local — not $script:* — so concurrent invocations
    # don't share state.
    $cachedListResponse = $null
    $listResponseFetched = $false
    $listFailed = $false
    $polledOutputsByRunId = @{}
}

process {
    if (-not $sessionOk) { return }

if ($Wait.IsPresent -and -not $PSBoundParameters.ContainsKey('RunId')) {
    Write-Error -Message '-Wait requires -RunId. Use Invoke-InforcerReport for batch polling.' `
        -ErrorId 'WaitRequiresRunId' -Category InvalidArgument
    return
}

# --- Optional polling stage (uses outputs endpoint to bypass list-endpoint lag) ---
$polledTerminal = $false
$polledOutputs = $null
$polledFailedTenants = $null
if ($Wait.IsPresent) {
    Write-Verbose "Polling run $RunId until terminal (timeout: ${TimeoutSeconds}s)..."
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    $interval = [Math]::Max($PollIntervalSeconds, 1)
    while ($true) {
        try {
            $probe = Test-InforcerReportRunTerminal -RunId $RunId -ErrorAction Stop
        } catch {
            Write-Error -Message $_.Exception.Message -ErrorId 'PollFailed' -Category ConnectionError
            return
        }
        if ($probe.IsTerminal) {
            $polledTerminal = $true
            $polledOutputs = $probe.Outputs
            $polledFailedTenants = $probe.FailedTenants
            $polledOutputsByRunId[$RunId.ToString()] = $polledOutputs
            break
        }
        if ((Get-Date) -ge $deadline) {
            Write-Error -Message "Timed out waiting for run $RunId to complete (waited ${TimeoutSeconds}s)." `
                -ErrorId 'PollTimeout' -Category OperationStopped
            return
        }
        Start-Sleep -Seconds $interval
        $interval = [Math]::Min($interval * 2, 15)
    }
}

# --- Fetch list once, reuse for every piped RunId ---
if (-not $listResponseFetched) {
    Write-Verbose 'GET /reports/runs'
    $listErr = $null
    $cachedListResponse = @(Invoke-InforcerApiRequest -Endpoint '/reports/runs' -Method GET -OutputType PowerShellObject -ObjectType ReportRun -ErrorVariable listErr)
    $listFailed = [bool]$listErr
    $listResponseFetched = $true
}
# A failed request returns nothing; an empty run list is still a result.
if ($listFailed) { return }

$runs = @($cachedListResponse)

if ($PSBoundParameters.ContainsKey('RunId')) {
    $needle = $RunId.ToString()
    # API uses 'runId' on list records; older code paths used 'id' — match either. Single pass.
    $matched = [System.Collections.Generic.List[object]]::new()
    foreach ($r in $runs) {
        $runIdProp = $r.PSObject.Properties['runId']
        if ($runIdProp -and (($runIdProp.Value -as [string]) -ieq $needle)) { [void]$matched.Add($r); continue }
        $idProp = $r.PSObject.Properties['id']
        if ($idProp -and (($idProp.Value -as [string]) -ieq $needle)) { [void]$matched.Add($r) }
    }
    $runs = $matched.ToArray()
    if ($runs.Count -eq 0) {
        if ($polledTerminal) {
            # Polling confirmed the run is terminal, but the list endpoint hasn't caught up.
            Write-Warning "Run $RunId is terminal but not yet visible in GET /reports/runs (4-minute propagation lag). Returning a synthesized record with outputs embedded."
            $runs = @([PSCustomObject]@{
                runId   = $needle
                status  = 'completed'
                outputs = @($polledOutputs)
            })
            if ($null -ne $polledFailedTenants) { $runs[0] | Add-Member -NotePropertyName 'failedTenants' -NotePropertyValue @($polledFailedTenants) }
        } elseif ($IncludeOutputs.IsPresent) {
            # -IncludeOutputs without -Wait: try a one-shot outputs probe to bypass the list-endpoint lag.
            try {
                $probe = Test-InforcerReportRunTerminal -RunId $RunId -ErrorAction Stop
            } catch {
                Write-Warning "Run $RunId not found in GET /reports/runs and outputs probe failed: $($_.Exception.Message)"
                return
            }
            if ($probe.IsTerminal) {
                Write-Warning "Run $RunId is terminal but not yet visible in GET /reports/runs (4-minute propagation lag). Returning a synthesized record with outputs embedded."
                $runs = @([PSCustomObject]@{
                    runId   = $needle
                    status  = 'completed'
                    outputs = @($probe.Outputs)
                })
                if ($null -ne $probe.FailedTenants) { $runs[0] | Add-Member -NotePropertyName 'failedTenants' -NotePropertyValue @($probe.FailedTenants) }
            } else {
                Write-Warning "Run $RunId is not yet terminal and not in GET /reports/runs. Try -Wait, or retry once the run completes."
                return
            }
        } else {
            Write-Warning "Run $RunId not found in GET /reports/runs. The list endpoint has a ~4-minute propagation lag; for fresh runs, pass -IncludeOutputs (or -Wait) to bypass via the outputs endpoint."
            return
        }
    } elseif ($polledTerminal) {
        # Attach polled outputs to the (single) matching run; the outputs endpoint's failedTenants is
        # current, the list record's can still be empty right after the run finished.
        foreach ($r in $runs) {
            if (-not $r.PSObject.Properties['outputs']) {
                $r | Add-Member -NotePropertyName 'outputs' -NotePropertyValue @($polledOutputs) -Force
            }
            if ($null -ne $polledFailedTenants) { $r | Add-Member -NotePropertyName 'failedTenants' -NotePropertyValue @($polledFailedTenants) -Force }
        }
    }
}

# --- Optionally embed outputs for every returned run ---
if ($IncludeOutputs.IsPresent -and -not $polledTerminal) {
    foreach ($r in $runs) {
        $idProp = $r.PSObject.Properties['runId']
        if (-not $idProp) { $idProp = $r.PSObject.Properties['id'] }
        $idValue = if ($idProp) { $idProp.Value -as [string] } else { $null }
        $idGuid = [guid]::Empty
        if (-not [guid]::TryParse($idValue, [ref]$idGuid)) {
            Write-Warning "Run record missing valid runId; cannot embed outputs."
            continue
        }
        # Skip if outputs are already attached (e.g. from synthesized lag-fallback record).
        $existing = $r.PSObject.Properties['outputs']
        if ($existing -and $existing.Value) { continue }
        try {
            $probe = Test-InforcerReportRunTerminal -RunId $idGuid -ErrorAction Stop
            if ($probe.IsTerminal) {
                if ($null -ne $probe.FailedTenants) { $r | Add-Member -NotePropertyName 'failedTenants' -NotePropertyValue @($probe.FailedTenants) -Force }
                if (-not $r.PSObject.Properties['outputs']) {
                    $r | Add-Member -NotePropertyName 'outputs' -NotePropertyValue @($probe.Outputs) -Force
                } else {
                    $r.PSObject.Properties['outputs'].Value = @($probe.Outputs)
                }
            } else {
                Write-Verbose "Run $idValue is not yet terminal; skipping outputs embedding."
            }
        } catch {
            Write-Warning "Failed to fetch outputs for run ${idValue}: $($_.Exception.Message)"
        }
    }
}

# --- Shape output ---
if ($OutputType -eq 'JsonObject') {
    # v1 list contract: always a JSON array (`[]` for no runs); beta keeps the 0.8.0 shape.
    if ($script:InforcerSession.ApiVersion -eq 'v1') { return ConvertTo-Json -InputObject @($runs) -Depth 100 }
    return ($runs | ConvertTo-Json -Depth 100)
}

foreach ($r in $runs) {
    if ($r -is [PSObject]) {
        $null = Add-InforcerPropertyAliases -InputObject $r -ObjectType ReportRun
        if ($r.PSObject.TypeNames[0] -ne 'InforcerCommunity.ReportRun') {
            $r.PSObject.TypeNames.Insert(0, 'InforcerCommunity.ReportRun')
        }
    }
}
$runs

} # end of process{} block
}
