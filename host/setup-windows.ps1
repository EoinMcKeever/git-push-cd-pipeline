#Requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
function Install-Package($Id) {
    Write-Host "Checking package: $Id"

    winget list --id $Id --exact --accept-source-agreements

    if ($LASTEXITCODE -eq 0) {
        Write-Host "$Id is already installed."
        return
    }

    Write-Host "Installing $Id"

    winget install --id $Id --exact `
        --accept-package-agreements `
        --accept-source-agreements

    if ($LASTEXITCODE -ne 0) {
        throw "Installation failed: $Id"
    }
}
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw 'Install or update Microsoft App Installer first.'
}
if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
    throw 'Windows Subsystem for Linux is unavailable. Enable Windows updates and WSL.'
}
$distros = ((wsl.exe --list --quiet 2>$null) -join "`n") -replace "`0", ''
if ($LASTEXITCODE -ne 0 -or $distros -notmatch '(?m)^\s*Ubuntu\s*$') {
    wsl.exe --install -d Ubuntu
    if ($LASTEXITCODE -ne 0) { throw 'WSL or Ubuntu installation failed.' }
    Write-Host 'Restart Windows if requested, initialise Ubuntu, then rerun this script.'
    exit 0
}

wsl.exe --set-default-version 2
if ($LASTEXITCODE -ne 0) { throw 'Cannot set WSL2 default.' }
wsl.exe -d Ubuntu --exec /bin/true
if ($LASTEXITCODE -ne 0) { throw 'Initialise Ubuntu first.' }
$listing = ((wsl.exe --list --verbose) -join "`n") -replace "`0", ''
if ($listing -notmatch '(?m)^\s*\*?\s*Ubuntu\s+\S+\s+2\s*$') {
    wsl.exe --set-version Ubuntu 2
    if ($LASTEXITCODE -ne 0) { throw 'WSL2 conversion failed.' }
}

Install-Package 'Tailscale.Tailscale'
powercfg /change standby-timeout-ac 0
if ($LASTEXITCODE -ne 0) { throw 'Power configuration failed.' }
$name = 'Start Ubuntu Hosting Server'
$action = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\wsl.exe" -Argument '-d Ubuntu --exec /bin/sleep infinity'
$trigger = New-ScheduledTaskTrigger -AtStartup
$trigger.Delay = 'PT30S'
$settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 10 -RestartInterval (New-TimeSpan -Minutes 1) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew
if (-not (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue)) {
    $cred = Get-Credential -UserName (whoami) -Message 'Enter the Windows account password (not PIN) for Ubuntu startup'
    if (-not $cred) { throw 'Credentials required.' }
    Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Settings $settings -User $cred.UserName -Password ($cred.GetNetworkCredential().Password) -RunLevel Limited | Out-Null
}
$t = Get-ScheduledTask -TaskName $name
$boot = @($t.Triggers | Where-Object { $_.CimClass.CimClassName -eq 'MSFT_TaskBootTrigger' -and $_.Enabled })
if ($boot.Count -eq 0 -or $t.Principal.LogonType -ne 'Password' -or $t.Principal.RunLevel -ne 'Limited' -or $t.Settings.ExecutionTimeLimit -ne 'PT0S' -or $t.Settings.StopIfGoingOnBatteries -or $t.Settings.DisallowStartIfOnBatteries -or $t.Settings.MultipleInstances -ne 'IgnoreNew' -or @($t.Actions).Count -ne 1 -or $t.Actions[0].Execute -ne $action.Execute -or $t.Actions[0].Arguments -ne $action.Arguments) { throw 'Existing startup task differs from expected configuration. Review Task Scheduler before continuing.' }
if ($t.Settings.RestartCount -ne 10 -or
    $t.Settings.RestartInterval -ne 'PT1M' -or
    @($boot | Where-Object {
        $_.Delay -eq 'PT30S'
    }).Count -eq 0) {
    throw 'Startup task restart or delay settings are incorrect.'
}
if ($t.State -ne 'Running') {
    Start-ScheduledTask -TaskName $name
}

for ($i = 0; $i -lt 15; $i++) {
    if ((Get-ScheduledTask -TaskName $name).State -eq 'Running') {
        break
    }

    Start-Sleep -Seconds 2
}

if ((Get-ScheduledTask -TaskName $name).State -ne 'Running') {
    throw 'Ubuntu startup task failed to remain running.'
}

wsl.exe --list --verbose
Get-ScheduledTask -TaskName $name | Select-Object TaskName,State
Write-Host 'Windows setup complete. Continue with Ubuntu setup.'
