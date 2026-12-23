# MigrationSkill.Tests.ps1
# The scripts of skills/baseline-migration: setup on Windows and macOS, the local module, and the comparison.
# Nothing is installed: winget and pwsh are stand-ins, and there are no network calls.

BeforeAll {
    $script:Scripts = Join-Path $PSScriptRoot '../skills/baseline-migration/scripts'
    $script:Pwsh = (Get-Process -Id $PID).Path
    $script:Repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

Describe 'Install-Module.ps1 -ModulePath' {
    It 'loads the local module from the repository or the module folder and installs nothing' {
        foreach ($path in $script:Repo, "$script:Repo/module", "$script:Repo/module/InforcerCommunity.psd1") {
            $out = & $script:Pwsh -NoProfile -Command "function Find-PSResource { 'GALLERY' }; & '$script:Scripts/Install-Module.ps1' -ModulePath '$path'; (Get-Command Get-InforcerBaselinePolicies).Name" *>&1 | Out-String
            $out | Should -Match 'is loaded from'; $out | Should -Match 'Get-InforcerBaselinePolicies'; $out | Should -Not -Match 'Installing|GALLERY'
        }
    }
    It 'changes nothing with -CheckOnly, and does not install a version that is too old' {
        $fake = "function Find-PSResource { [pscustomobject]@{ Version = '1.4.0' } }; function Install-PSResource { 'FAKE-DOWNLOAD' }; function Get-Module { }"
        $out = & $script:Pwsh -NoProfile -Command "$fake; & '$script:Scripts/Install-Module.ps1' -CheckOnly" *>&1 | Out-String
        $LASTEXITCODE | Should -Be 1; $out | Should -Match 'installed none, newest 1\.4\.0'; $out | Should -Not -Match 'FAKE-DOWNLOAD|Installing'
        $out = & $script:Pwsh -NoProfile -Command "$fake; & '$script:Scripts/Install-Module.ps1'" *>&1 | Out-String
        $out | Should -Match 'Nothing was installed'; $out | Should -Not -Match 'FAKE-DOWNLOAD'
        foreach ($f in 'setup-mac.sh', 'setup-windows.ps1') { Get-Content "$script:Scripts/$f" -Raw | Should -Match '-CheckOnly.*exit \$' }
    }
    It 'refuses a folder without the module and a module that is too old' {
        { & "$script:Scripts/Install-Module.ps1" -ModulePath $TestDrive } | Should -Throw '*No InforcerCommunity.psd1*'
        { & "$script:Scripts/Install-Module.ps1" -ModulePath $script:Repo -Minimum 99.0 } | Should -Throw '*99.0 or later*'
    }
}

Describe 'setup-windows.ps1' {
    It 'is ASCII, and Windows PowerShell 5.1 can read it' {
        $text = Get-Content "$script:Scripts/setup-windows.ps1" -Raw
        $text | Should -Not -Match '[^\x00-\x7F]'
        # Operators and syntax that 5.1 does not have.
        $text | Should -Not -Match '\?\?|\?\.|&&|\|\||-AsHashtable|ForEach-Object -Parallel'
    }
    It '<Name>' -ForEach @(
        @{ Name = 'installs PowerShell 7 with winget when it is missing, then loads the module'; Winget = $true; Code = 0; Match = 'winget install --id Microsoft.PowerShell[\s\S]*is loaded from[\s\S]*Ready' }
        @{ Name = 'points to the download when winget is missing too'; Winget = $false; Code = 1; Match = 'releases/latest' }
        @{ Name = 'only reports with -CheckOnly'; Winget = $true; Check = $true; Code = 1; Match = 'PowerShell 7: missing' }
    ) {
        $root = "$TestDrive/$([guid]::NewGuid().Guid)"; $null = New-Item -ItemType Directory $root
        # A computer without pwsh: Get-Command finds none, and winget puts one in Program Files.
        $command = "
            `$env:ProgramFiles = '$root'; `$env:LOCALAPPDATA = '$root'; `$env:PATH = '$root'
            function Get-Command { param(`$Name, [switch]`$All, `$ErrorAction) if (`$Name -eq 'winget' -and `$$Winget) { 'winget' } }
            function winget { Write-Host ""winget `$args""; `$null = New-Item -ItemType Directory -Force '$root/PowerShell/7'; `$null = New-Item -ItemType SymbolicLink -Path '$root/PowerShell/7/pwsh.exe' -Target '$script:Pwsh'; `$global:LASTEXITCODE = 0 }
            & '$script:Scripts/setup-windows.ps1' -ModulePath '$script:Repo' $(if ($Check) { '-CheckOnly' }); exit `$LASTEXITCODE"
        $out = & $script:Pwsh -NoProfile -Command $command *>&1 | Out-String
        $LASTEXITCODE | Should -Be $Code
        $out | Should -Match $Match
    }
}

Describe 'setup-mac.sh' -Skip:(-not $IsMacOS) {
    It 'loads the local module when PowerShell 7 is there' {
        $out = & sh "$script:Scripts/setup-mac.sh" --module-path $script:Repo *>&1 | Out-String
        $LASTEXITCODE | Should -Be 0; $out | Should -Match 'is loaded from[\s\S]*Ready'
    }
    It 'reports a missing PowerShell 7 and installs nothing with --check' {
        $out = & /usr/bin/env -i PATH=/usr/bin:/bin PWSH_LOCATIONS= sh "$script:Scripts/setup-mac.sh" --check *>&1 | Out-String
        $LASTEXITCODE | Should -Be 1; $out | Should -Match 'missing'
    }
}

Describe 'Compare-Baselines.ps1' {
    It 'makes the page and the file from two backups, without signing in' {
        $backup = { param($name, $value) @{ format = 'InforcerBaselineBackup'; schemaVersion = 1; savedAt = '2026-01-02T00:00:00Z'; baseline = @{ id = $name; name = $name }; policyCount = 1; withoutSettings = @(); policies = @(@{ id = 'p'; displayName = 'Sharing'; inforcerPolicyTypeName = 'SharePoint'; product = 'SharePoint'; primaryGroup = 'All'; secondaryGroup = 'Settings'; policyData = @{ sharing = $value } }) } | ConvertTo-Json -Depth 20 | Set-Content "$TestDrive/$name.json"; "$TestDrive/$name.json" }
        $old = & $backup 'Old' 'on'; $new = & $backup 'New' 'off'; $catalog = "$TestDrive/home/.inforcercommunity/data"; $null = New-Item -ItemType Directory -Force $catalog; '[]' | Set-Content "$catalog/settings.json"
        $out = & $script:Pwsh -NoProfile -Command "`$env:HOME = '$TestDrive/home'; `$env:USERPROFILE = '$TestDrive/home'; `$env:CI = '1'; & '$script:Scripts/Compare-Baselines.ps1' -From '$old' -To '$new' -OutputPath '$TestDrive/result' -ModulePath '$script:Repo'" *>&1 | Out-String
        $out | Should -Match 'Page: '
        $page = @(Get-ChildItem "$TestDrive/result/comparison-Old-vs-New-*.html"); $page.Count | Should -Be 1; Get-Content $page[0].FullName -Raw | Should -Match '"move":true'
        (Get-Content "$TestDrive/result/migration.json" -Raw | ConvertFrom-Json -Depth 50).counts.different | Should -Be 1
    }
}
