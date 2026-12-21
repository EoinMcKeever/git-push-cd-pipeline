#Requires -RunAsAdministrator
param(
    [string]$Distro = 'Ubuntu',

    [ValidateRange(1, 65535)]
    [int]$CoolifyPort = 8000,

    [ValidateRange(1, 65535)]
    [int]$DashboardHttpsPort = 8443
)
$ErrorActionPreference='Stop'
$script:results=@()
function Check($Name,[scriptblock]$Test,$Fix) {
    try { $ok=[bool](& $Test) } catch { $ok=$false }
    $script:results += [pscustomobject]@{Check=$Name;Passed=$ok;Fix=$Fix}
    if ($ok) { Write-Host "[PASS] $Name" -ForegroundColor Green } else { Write-Host "[FAIL] $Name - $Fix" -ForegroundColor Red }
}
function Linux($Command) { & wsl.exe -d $Distro -u root --exec bash -c $Command 2>$null | Out-Null; return ($LASTEXITCODE -eq 0) }
Check 'Ubuntu running under WSL2' { $s=((wsl.exe --list --verbose)-join "`n") -replace "`0",''; $s -match ('(?m)^\s*\*?\s*'+[regex]::Escape($Distro)+'\s+Running\s+2\s*$') } 'Check WSL and startup task.'
$running=$results[-1].Passed
Check 'Startup task running' { (Get-ScheduledTask -TaskName 'Start Ubuntu Hosting Server').State -eq 'Running' } 'Inspect Task Scheduler.'
Check 'Enabled boot trigger' { $t=Get-ScheduledTask -TaskName 'Start Ubuntu Hosting Server'; @($t.Triggers | Where-Object {$_.CimClass.CimClassName -eq 'MSFT_TaskBootTrigger' -and $_.Enabled}).Count -gt 0 } 'Add enabled At Startup trigger.'
if ($running) {
    Check 'Systemd' { Linux 'test "$(ps -p 1 -o comm=)" = systemd' } 'Check /etc/wsl.conf.'
    Check 'Docker active' { Linux 'systemctl is-active --quiet docker' } 'Inspect Docker service.'
    Check 'Docker enabled' { Linux 'systemctl is-enabled --quiet docker' } 'Enable Docker service.'
    Check 'Docker responds' { Linux 'docker info' } 'Inspect Docker logs.'
    Check 'Compose installed' { Linux 'docker compose version' } 'Check Compose installation.'
    Check 'SSH active' { Linux 'systemctl is-active --quiet ssh' } 'Inspect SSH service.'
    Check 'Coolify running' { Linux 'test "$(docker inspect -f "{{.State.Running}}" coolify)" = true' } 'Inspect Coolify logs.'
} else { Write-Host '[SKIP] Seven Linux checks: Ubuntu stopped.' }
Check 'Local dashboard' { (Invoke-WebRequest -Uri "http://127.0.0.1:$CoolifyPort" -UseBasicParsing -TimeoutSec 10).StatusCode -eq 200 } 'Check Coolify and localhost forwarding.'
Check 'Tailscale service running' { (Get-Service Tailscale).Status -eq 'Running' } 'Inspect Tailscale service.'
Check 'Tailscale automatic startup' { (Get-Service Tailscale).StartType -eq 'Automatic' } 'Check service startup.'
$status=$null
try { $ts=Join-Path $env:ProgramFiles 'Tailscale\tailscale.exe'; $json=& $ts status --json; if ($LASTEXITCODE -eq 0) {$status=$json | ConvertFrom-Json} } catch {}
Check 'Tailscale connected' { $status.BackendState -eq 'Running' } 'Authenticate Tailscale.'
Check 'HTTPS dashboard' { if (-not $status.Self.DNSName) {return $false}; $dnsName=$status.Self.DNSName.TrimEnd('.'); (Invoke-WebRequest -Uri "https://${dnsName}:${DashboardHttpsPort}" -UseBasicParsing -TimeoutSec 15).StatusCode -eq 200 } 'Check Serve, DNS and HTTPS.'
$total = 15
$failed = @($results | Where-Object {-not $_.Passed}).Count
$passed = $results.Count - $failed
$skipped = $total - $results.Count

Write-Host ""
Write-Host "Passed: $passed / $total"
Write-Host "Failed: $failed"
Write-Host "Skipped: $skipped"

if ($failed -gt 0 -or $skipped -gt 0) {
    exit 1
}
Write-Host 'All host verification checks passed.' -ForegroundColor Green
Write-Host 'Complete the remote reboot test before using the host.'
exit 0
