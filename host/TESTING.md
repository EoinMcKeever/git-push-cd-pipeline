# Host Installation — Acceptance Tests

**Status:** Pending fresh-hardware validation.

Complete this checklist on a fresh Windows 11 hosting environment before marking the installation toolkit as validated.

## Clean installation

- [ ] Install on a fresh Windows 11 environment.
- [ ] Install WSL2 and Ubuntu.
- [ ] Resume installation after a Windows restart.
- [ ] Initialise the Ubuntu user.
- [ ] Install Tailscale.
- [ ] Configure the Windows startup task.
- [ ] Install Docker Engine and Docker Compose.
- [ ] Install Coolify.
- [ ] Configure SSH.
- [ ] Configure private HTTPS networking.
- [ ] Complete all 15 automated verification checks with zero failures and zero skipped checks.

## Repeat execution

- [ ] Rerun Windows setup without breaking existing configuration.
- [ ] Rerun Ubuntu setup without reinstalling Coolify.
- [ ] Rerun network setup without removing unrelated routes.
- [ ] Confirm existing application data remains intact.

## Failure handling

- [ ] Detect missing administrator permissions.
- [ ] Detect missing virtualisation support.
- [ ] Detect an invalid scheduled task.
- [ ] Detect conflicting Docker installations.
- [ ] Detect stopped Docker services.
- [ ] Detect unavailable Coolify containers.
- [ ] Detect disconnected Tailscale clients.
- [ ] Detect unavailable HTTPS routes.
- [ ] Return a non-zero exit code when host verification fails or is incomplete.

## Security

- [ ] No credentials committed to Git.
- [ ] No public dashboard exposure.
- [ ] No router port forwarding required.
- [ ] No Tailscale Funnel exposure.
- [ ] Configure the Tailscale policy using the supplied template.
- [ ] Validate Tailscale access policy tests.
- [ ] Configure repository-specific GitHub workload identity.
- [ ] Confirm CI runners can access the required HTTPS ports.
- [ ] Confirm CI runners cannot access unauthorised ports or devices.
- [ ] Confirm Coolify API credentials have only the required permissions.

## End-to-end deployment

- [ ] Create an independent GitHub repository from the starter project.
- [ ] Run the application locally.
- [ ] Pass automated application tests.
- [ ] Build and validate the Docker image.
- [ ] Publish the image to the new repository's container registry.
- [ ] Configure Coolify to pull the published image.
- [ ] Configure GitHub deployment secrets and variables.
- [ ] Push an application change to the main branch.
- [ ] Confirm GitHub Actions triggers Coolify deployment automatically.
- [ ] Confirm the workflow waits for deployment completion.
- [ ] Confirm the deployed application passes its health check.
- [ ] Confirm the deployed revision matches the GitHub commit SHA.
- [ ] Confirm a deliberately failing test prevents image promotion and deployment.
- [ ] Confirm unsuccessful deployment verification fails the workflow.

## Multiple application hosting

- [ ] Deploy a second independent application.
- [ ] Configure separate application ports and deployment credentials.
- [ ] Verify both applications are accessible.
- [ ] Deploy an update to one application.
- [ ] Confirm the other application remains unaffected.

## Unattended restart

- [ ] Restart Windows.
- [ ] Leave Windows at the login screen.
- [ ] Verify Ubuntu starts automatically.
- [ ] Verify Docker starts automatically.
- [ ] Verify Coolify becomes available.
- [ ] Verify remote HTTPS access from another device.
- [ ] Verify deployed applications remain available after restart.

## Performance

- [ ] Record total installation time.
- [ ] Record number of manual actions.
- [ ] Record application deployment time.
- [ ] Identify unnecessary setup steps.
- [ ] Update documentation based on observed issues.

## Acceptance criteria

The project is considered validated when all applicable acceptance tests pass and an independent developer can install the hosting infrastructure and automatically deploy an application using the repository documentation.

Record any failed or incomplete tests before publishing a validated release.

Disaster recovery, advanced monitoring, automatic rollback and public application hosting are outside the scope of this release.