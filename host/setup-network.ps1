#Requires -RunAsAdministrator
param(
    [ValidateRange(1, 65535)]
    [int]$CoolifyPort = 8000,

    [ValidateRange(1, 65535)]
    [int]$DashboardHttpsPort = 8443
)
$ErrorActionPreference = 'Stop'
$ts = Join-Path $env:ProgramFiles 'Tailscale\tailscale.exe'
if (-not (Test-Path $ts)) { throw 'Install Tailscale first.' }
function Invoke-TS { & $ts @args; if ($LASTEXITCODE -ne 0) { throw "Tailscale command failed: $args" } }
Set-Service Tailscale -StartupType Automatic
Start-Service Tailscale
$status = Invoke-TS status --json | ConvertFrom-Json
if ($status.BackendState -ne 'Running') { Invoke-TS up --unattended=true }
Invoke-TS set --unattended=true
$status = Invoke-TS status --json | ConvertFrom-Json
if ($status.BackendState -ne 'Running' -or -not $status.Self.DNSName) { throw 'Tailscale is not connected or DNS name unavailable.' }
$dnsName = $status.Self.DNSName.TrimEnd('.')
if (-not (Test-NetConnection 127.0.0.1 -Port $CoolifyPort -InformationLevel Quiet)) { throw 'Coolify is not reachable locally.' }
Invoke-TS serve status
Invoke-TS funnel status
if ((Read-Host "Confirm no public Funnel exposure and configure HTTPS port ${DashboardHttpsPort}? (y/n)") -ne 'y') { throw 'Routing not configured.' }
Invoke-TS serve --bg "--https=$DashboardHttpsPort" "http://127.0.0.1:$CoolifyPort"
$url = "https://${dnsName}:${DashboardHttpsPort}"
$r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 30
Write-Host "Dashboard: $url (HTTP $($r.StatusCode))"
Invoke-TS serve status
Write-Host 'Verify from another tailnet device and confirm Run Unattended.'
