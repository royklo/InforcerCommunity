function Get-InforcerBaselinePolicies {
    <#
    .SYNOPSIS
        Gets every policy in a baseline with its settings, for your own and shared baselines, and can save them as a backup.

        Required API scope(s): none; the API-key (beta) API has no policy snapshot search.
        Required permission: View on Tenants > Backup & Restore; Intune policies also need View on Tenants >
        Intune Assignments, every other product View on Tenants > Policies; Baselines to use a name (API client).

    .DESCRIPTION
        Reads inforcer's latest snapshot of each policy in the baseline (Get-InforcerPolicySnapshot -BaselineId
        -IncludePolicyData). No tenant has to be aligned to the baseline and nothing has to be deployed. The output
        has the property names of Get-InforcerTenantPolicies, so both can be used the same way.

        With -OutputPath the policies are saved to one dated JSON file, which Compare-InforcerEnvironments can
        read later with -SourceBackupPath or -DestinationBackupPath. The file holds the full policy
        configuration, including scripts: store it like any other confidential export.

        Assignments are not included. inforcer leaves out policies the API client may not read without saying so:
        check the number of policies per product, shown when a backup is saved, against the inforcer portal.

        Needs a login with an API client (Connect-Inforcer -ClientId -ClientSecret).

    .PARAMETER Format
        Raw (default).

    .PARAMETER BaselineId
        Baseline GUID or name. Accepts baselines from the pipeline, so Get-InforcerBaseline can be piped in.

    .PARAMETER OutputPath
        Folder to save the backup in; created when it does not exist. An existing file is never overwritten.

    .PARAMETER OutputType
        PowerShellObject (default) or JsonObject (a JSON array, Depth 100). Ignored with -OutputPath.

    .EXAMPLE
        Get-InforcerBaselinePolicies -BaselineId 'Contoso Baseline'

        Every policy in the baseline, with its settings in the policyData property.

    .EXAMPLE
        Get-InforcerBaselinePolicies -BaselineId 'Contoso Baseline' -OutputPath ./backup

        Saves the baseline to ./backup/baseline-Contoso-Baseline-<date>.json.

    .EXAMPLE
        Get-InforcerBaselinePolicies -BaselineId 'Contoso Baseline' -OutputType JsonObject

        The policies as a JSON array.

    .EXAMPLE
        Get-InforcerBaseline | Get-InforcerBaselinePolicies -OutputPath ./backup

        Saves every baseline you can read, one file each.

    .OUTPUTS
        PSObject (InforcerCommunity.Policy), String (JSON array), or System.IO.FileInfo with -OutputPath

    .LINK
        https://github.com/royklo/InforcerCommunity/blob/main/docs/CMDLET-REFERENCE.md#get-inforcerbaselinepolicies

    .LINK
        Get-InforcerTenantPolicies
    #>
    [CmdletBinding()]
    [OutputType([PSObject], [string], [System.IO.FileInfo])]
    param(
        [Parameter(Mandatory = $false)]
        [ValidateSet('Raw')]
        [string]$Format = 'Raw',

        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$BaselineId,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$OutputPath,

        [Parameter(Mandatory = $false)]
        [ValidateSet('PowerShellObject', 'JsonObject')]
        [string]$OutputType = 'PowerShellObject'
    )

    process {
        if ($OutputPath) { $null = Test-InforcerSafeOutputPath -Path $OutputPath }
        $BaselineId = $BaselineId.Trim()

        # Session, login type and an unknown name are checked by Get-InforcerPolicySnapshot. Its warning names
        # snapshot ids only; the one below names the policies.
        $policies = @(Get-InforcerPolicySnapshot -BaselineId $BaselineId -IncludePolicyData -WarningAction SilentlyContinue `
                -ErrorAction SilentlyContinue -ErrorVariable snapshotErr | ConvertFrom-InforcerPolicySnapshot)
        foreach ($problem in @($snapshotErr)) { $PSCmdlet.WriteError($problem) }
        if ($snapshotErr) { return }
        if (-not $policies.Count) {
            Write-Error -Message "No policies found for baseline '$BaselineId'. Check that the baseline exists, is shared with you, and that the API client has View on Backup & Restore, Policies and Intune Assignments." -ErrorId 'BaselineEmpty' -Category ObjectNotFound
            return
        }

        $withoutSettings = @($policies | Where-Object { $null -eq $_.policyData } | ForEach-Object { "$($_.displayName) ($($_.inforcerPolicyTypeName))" })
        if ($withoutSettings.Count) {
            Write-Warning "$($withoutSettings.Count) of $($policies.Count) policies in baseline '$BaselineId' came back without settings: $($withoutSettings -join '; '). Run the command again; if they stay missing, check the permissions of the API client."
        }

        if (-not $OutputPath) {
            if ($OutputType -eq 'JsonObject') { return ConvertTo-Json -InputObject $policies -Depth 100 }
            foreach ($policy in $policies) { EnrichPolicyObject $policy }
            return $policies
        }

        $baseline = $policies[0].baselines | Where-Object { $_.id -eq $BaselineId -or $_.name -eq $BaselineId } | Select-Object -First 1
        $savedAt = [datetime]::UtcNow
        $backup = [ordered]@{
            format          = 'InforcerBaselineBackup'
            schemaVersion   = 1
            moduleVersion   = "$($MyInvocation.MyCommand.Module.Version)"
            savedAt         = $savedAt.ToString('o')
            baseline        = [ordered]@{ id = "$($baseline.id)"; name = "$($baseline.name)" }
            policyCount     = $policies.Count
            withoutSettings = $withoutSettings
            policies        = $policies
        }
        $safeName = ($(if ($baseline.name) { $baseline.name } else { $BaselineId }) -replace '[^\w\-]', '-') -replace '-{2,}', '-'
        $file = Join-Path $OutputPath "baseline-$safeName-$($savedAt.ToString('yyyy-MM-dd-HHmmss')).json"
        try {
            if (-not (Test-Path -LiteralPath $OutputPath)) { $null = New-Item -ItemType Directory -Force -Path $OutputPath -ErrorAction Stop }
            ConvertTo-Json -InputObject $backup -Depth 100 -Compress | Out-File -LiteralPath $file -Encoding utf8 -NoClobber -ErrorAction Stop
        } catch {
            Write-Error -Message "The backup of baseline '$BaselineId' was not saved: $($_.Exception.Message)" -ErrorId 'BackupNotSaved' -Category WriteError
            return
        }
        $perProduct = @($policies | Group-Object product | Sort-Object Name | ForEach-Object { "$($_.Name) $($_.Count)" }) -join ', '
        Write-Host "Saved $($policies.Count) policies: $perProduct" -ForegroundColor Green
        Get-Item -LiteralPath $file
    }
}
