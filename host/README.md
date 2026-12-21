# Hosting PC — installation guide

**Status:** v0.1 draft. The architecture has been used on an existing host; these consolidated scripts have not been tested together on fresh hardware. Estimated setup: 30–60 minutes, excluding Windows installation and updates.

## Quick start

1. Download the repository ZIP and extract to `C:\Hosting\git-push-cd-pipeline`.
2. In administrator PowerShell, run `cd C:\Hosting\git-push-cd-pipeline\host`, `Set-ExecutionPolicy -Scope Process Bypass`, then `.\setup-windows.ps1`. Restart if prompted, initialise Ubuntu and rerun.
3. In Ubuntu, run `cd /mnt/c/Hosting/git-push-cd-pipeline/host` and `bash setup-ubuntu.sh`. Ensure systemd is enabled first. Create the Coolify administrator account at http://localhost:8000 and validate localhost.
4. Sign into Tailscale, enable MagicDNS, HTTPS certificates and Run Unattended. In administrator PowerShell in the host folder, run `.\setup-network.ps1`. Review existing routes and confirm the prompt.
5. Review and integrate `tailscale-policy.json` as described below.
6. Run `.\verify-host.ps1`. Test from a second device, then reboot and test again without signing into Windows.

Read the detailed instructions below for every manual step.

## Prerequisites

Windows 11, administrator access, Windows account password (not PIN), hardware virtualisation enabled, internet access and Microsoft App Installer (Winget). A Tailscale account is required; GitHub is needed for subsequent application deployment. Recommended for small projects: 4 cores, 8 GB RAM minimum (16 GB preferred), 50 GB free SSD space. Use a fresh dedicated host. Docker Desktop is not required; do not enable its Ubuntu integration. Review scripts before running them.

## 1. Download the repository

**Where:** Hosting PC, browser and File Explorer.

Select **Code → Download ZIP** in the GitHub repository. Extract it, create `C:\Hosting`, and move/rename the extracted repository to `C:\Hosting\git-push-cd-pipeline`. Confirm the `host` folder contains this README, TESTING.md, tailscale-policy.json and four setup/verification scripts. Bash files must have LF line endings.

## 2. Configure Windows

**Where:** Hosting PC, Windows PowerShell as Administrator, using the same account that owns Ubuntu. Search for Windows PowerShell in Start, right-click, choose Run as administrator and accept UAC.

```powershell
cd C:\Hosting\git-push-cd-pipeline\host
Set-ExecutionPolicy -Scope Process Bypass
.\setup-windows.ps1
```

The first run installs WSL/Ubuntu if missing and may stop for initialisation. Restart if requested. Open Ubuntu from Start; wait for installation and create a Linux username and password. Password characters are not displayed. Close Ubuntu, reopen administrator PowerShell, repeat the commands above. If prompted for scheduled task credentials, enter the Windows account password, not the Windows Hello PIN. The script installs Tailscale, disables AC sleep and creates the startup task. Existing mismatched tasks are rejected rather than overwritten.

Verify:

```powershell
wsl --list --verbose
Get-ScheduledTask -TaskName 'Start Ubuntu Hosting Server'
```

Expected: Ubuntu Running, VERSION 2; task Running (allow a few seconds). If an existing task is rejected, inspect its account, action, enabled At Startup trigger (30-second delay), run whether logged on or not, limited privileges, no time limit, restart every minute up to 10 times, battery settings and IgnoreNew instance policy. The action is `wsl.exe -d Ubuntu --exec /bin/sleep infinity`. Correct the task in Task Scheduler or remove it only after confirming it belongs to this toolkit, then rerun setup. If virtualisation is disabled, enable it in BIOS/UEFI. If Winget is missing, install/update Microsoft App Installer.

## 3. Configure Ubuntu

**Where:** Hosting PC, Ubuntu terminal (normal Linux user).

```bash
ps -p 1 -o comm=
```

Expected: `systemd`. If not, run `sudo nano /etc/wsl.conf` and add or update the following section, preserving other settings:

```ini
[boot]
systemd=true
```

Save with Ctrl+O, Enter, Ctrl+X. In administrator PowerShell run:

```powershell
Stop-ScheduledTask -TaskName 'Start Ubuntu Hosting Server'
wsl --shutdown
Start-ScheduledTask -TaskName 'Start Ubuntu Hosting Server'
```

This stops all WSL distributions; ensure nothing important is running. Reopen Ubuntu and check systemd again.

```bash
cd /mnt/c/Hosting/git-push-cd-pipeline/host
bash setup-ubuntu.sh
```

Enter your Linux password when sudo prompts. The script installs SSH and uses the official Coolify installer to install Docker Engine, Compose and Coolify. Wait for the dashboard check to succeed. If Docker Desktop integration is detected, disable it in Docker Desktop settings and investigate before retrying. Do not remove existing Docker data blindly.

Open http://localhost:8000 on the host immediately. Create the administrator account with a strong unique password. In Coolify, open Servers, select localhost and complete server validation if required. Do not expose the dashboard publicly. Use a trusted network during initial account creation; check firewall and LAN exposure before proceeding.

```bash
systemctl is-active docker
systemctl is-active ssh
sudo docker ps
```

Expected: both services active and Coolify/supporting containers running.

## 4. Private networking

**Where:** Hosting PC, browser and administrator PowerShell.

Open Tailscale from Start, sign in through the browser and confirm the machine appears at https://login.tailscale.com/admin. In DNS settings enable MagicDNS and HTTPS certificates; accept the notice (certificate hostnames may appear in public transparency logs). In the Windows system tray Tailscale preferences enable Run Unattended.

```powershell
cd C:\Hosting\git-push-cd-pipeline\host
Set-ExecutionPolicy -Scope Process Bypass
.\setup-network.ps1
```

Authenticate if prompted. Review the displayed Serve and Funnel routes. If any public Funnel route exists, stop and resolve it before continuing. Enter `y` only if you intend to configure/replace the dashboard route on port 8443. The script enables unattended mode and prints your actual HTTPS URL, for example `https://your-host.your-tailnet.ts.net:8443`. Save the real URL.

Install Tailscale on your development PC, sign into the same tailnet and open the URL. Expect the Coolify login page. Do not enable Funnel or router port forwarding. Check Windows firewall and WSL networking to ensure port 8000 is not accessible from unintended networks. Review the tailnet access policy before adding CI agents; restrict CI to the dashboard deployment and application verification ports. This toolkit does not modify access policies automatically.

## 5. Configure Tailscale access permissions

The `tailscale-policy.json` file provides a reusable access policy template for a dedicated tailnet.

1. Open the [Tailscale administration console](https://login.tailscale.com/admin).
2. Locate the hosting PC under Machines and copy its Tailscale IPv4 address.
3. Open `host/tailscale-policy.json` and replace the placeholder address `100.64.0.1` with that address.
4. Open Access Controls in the administration console.
5. Review and integrate the template with your existing access policy.
6. Validate the policy tests and save.

The template grants GitHub Actions runners using `tag:ci` access to the hosting server on:

- TCP 8443: Coolify deployment API and deployment status verification.
- TCP 443: Application health and revision verification.

The template does not grant CI direct access to SSH (22), the internal Coolify dashboard (8000), or the first application's local port (8001). Its tests check these restrictions. Other existing grants or ACLs may allow broader access. Do not blindly overwrite an existing policy; preserve required user access and remove conflicting broad CI permissions. The shared CI tag does not isolate applications on the same host. If you change HTTPS ports, update the grants and tests accordingly.

GitHub workload identity configuration belongs to the per-application deployment instructions. Do not enable Funnel or public port forwarding.

## 6. Verify and reboot

**Where:** Hosting PC, administrator PowerShell.

```powershell
cd C:\Hosting\git-push-cd-pipeline\host
Set-ExecutionPolicy -Scope Process Bypass
.\verify-host.ps1
```

Expected: 15/15 passed, zero failures and zero skipped checks. Resolve all failures before proceeding. From another Tailscale device, confirm the dashboard loads. Ensure no important work is running, then execute `Restart-Computer`. Leave the host at the Windows login screen. Wait approximately two minutes (longer for updates), and check the dashboard from the development PC again. This is the actual unattended recovery test; local diagnostics alone cannot prove it.

## 7. Connect applications

Once all host verification checks and the remote reboot test pass, the hosting infrastructure is ready.

Return to the [main README](../README.md) for the application deployment instructions covering GitHub Actions, GitHub Container Registry (GHCR), Coolify application registration and Tailscale workload identity. These instructions are being finalized separately.

Host installation is a one-time process. Additional applications can be deployed without reinstalling the hosting infrastructure.

Example application routing: bind the application to localhost port 8001 and run `tailscale serve --bg http://127.0.0.1:8001` on Windows after reviewing existing routes. This uses private HTTPS port 443; additional applications need distinct HTTPS ports or a separately designed routing scheme. Update the CI access policy for any additional verification ports.

## Troubleshooting

| Problem | Action |
|---|---|
| PowerShell blocks scripts | Use process-scoped execution policy as above; review scripts first. |
| WSL installation fails | Task Manager → Performance → CPU → Virtualisation; check Windows updates. |
| Ubuntu stopped after reboot | Inspect scheduled task trigger, credentials, account and action. |
| Coolify unavailable | In Ubuntu run `sudo docker ps -a`, `sudo systemctl status docker`, `sudo docker logs --tail 100 coolify`. |
| Tailscale 502 | Check `wsl --list --verbose`, `Test-NetConnection localhost -Port 8000`, and `tailscale serve status`. |
| HTTPS fails | Check both devices, MagicDNS, certificates, access policy and port. |
| Bash reports CRLF errors | Save setup-ubuntu.sh with LF line endings in VS Code. |

## Maintenance and limitations

The installer downloads the current Coolify installer; versions are not pinned. The Docker conflict check is basic, not a full audit. Windows diagnostics assume English WSL output. Existing task checks do not prove stored credentials are valid. Backup automation, public hosting and disaster recovery are outside the host toolkit scope. Application deployment is configured separately. Complete TESTING.md on suitable hardware before calling this release validated.

Official documentation: [WSL](https://learn.microsoft.com/en-us/windows/wsl/), [Docker](https://docs.docker.com/engine/), [Coolify](https://coolify.io/docs/), [Tailscale](https://tailscale.com/kb/).
