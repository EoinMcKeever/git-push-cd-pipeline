# Git Push CD Pipeline

A reusable CI/CD pipeline for deploying applications to self-hosted infrastructure.

The project allows developers to build and test applications locally, push changes to GitHub and automatically deploy them to their own hosting server.

A FastAPI application is included as a working example.

## How it works

Each validated image is tagged with its Git commit SHA. Successful releases are promoted to the stable tag, which Coolify uses for deployment

```mermaid
flowchart TD
    A[Development PC] --> B[GitHub]
    B --> C[Automated Tests]
    C --> D[Docker Build and Validation]
    D --> E[GitHub Container Registry]
    E --> F[Coolify]
    F --> G[Hosting PC]
    G --> H[Deployment Verification]
```

Pull requests are tested before merging. Changes pushed to `main` are tested, built, published and deployed automatically when deployment is enabled.

The pipeline verifies that the deployed application is healthy and running the expected commit.

## Technology

| Technology | Purpose |
|---|---|
| Python / FastAPI | Example application |
| Pytest | Application testing |
| Docker / Compose | Containerisation |
| GitHub Actions | CI/CD |
| GitHub Container Registry | Container image storage |
| Coolify | Application deployment and management |
| Tailscale | Private network access |
| WSL2 / Ubuntu | Windows hosting environment |

## Repository structure

```text
.github/workflows/    CI/CD workflows
app/                  Example application
host/                 Hosting setup and documentation
scripts/              Build, validation and publishing
tests/                Application tests
Dockerfile            Container configuration
compose.yaml          Local container environment
```

## Getting started

### 1. Create your own repository

Clone this repository and create an empty repository under your own GitHub account.

```bash
git clone https://github.com/EoinMcKeever/git-push-cd-pipeline.git
cd git-push-cd-pipeline

git remote set-url origin https://github.com/YOUR_USERNAME/YOUR_REPOSITORY.git
git push -u origin main
```

The pipeline uses the current repository name to determine the container registry location.

### 2. Run locally

Docker and Docker Compose are required on the development machine.

```bash
docker compose up --build -d
```

The example application is available at:

- Application: http://localhost:8080
- API documentation: http://localhost:8080/docs
- Health check: http://localhost:8080/health

To stop the application:

```bash
docker compose down
```

### 3. Run tests

Python 3.12 is used by the CI pipeline and is recommended for local development.

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python -m pytest
```

### 4. Set up the hosting PC

The supplied installation scripts configure a Windows 11 machine with WSL2, Ubuntu, Docker, Coolify and Tailscale.

Follow the [host installation guide](host/README.md) before continuing.

Host installation only needs to be completed once. Multiple applications can use the same hosting infrastructure.

### 5. Configure Coolify

After pushing to `main`, GitHub Actions publishes the container image to:

```text
ghcr.io/YOUR_USERNAME/YOUR_REPOSITORY:stable
```

Use lowercase letters in the image path.

In Coolify:

1. Create a project and add a Docker Image resource.
2. Enter the published container image.
3. Configure registry authentication if the image is private.
4. Set the application port to `8000`.
5. Map the application to `127.0.0.1:8001:8000`.
6. Enable the HTTP health check using `/health` on port `8000`.
7. Deploy the application.

For private images, configure GHCR authentication using a GitHub token with `read:packages` permission and access to the package.

On the hosting PC, configure private application access using PowerShell:

```powershell
tailscale serve --bg http://127.0.0.1:8001
```

Save the HTTPS address returned by Tailscale.

### 6. Configure deployment access

Apply the Tailscale access policy described in the host installation guide.

Create a Tailscale workload identity for your GitHub repository using the GitHub Actions OIDC issuer:

```text
https://token.actions.githubusercontent.com
```

Restrict the identity to the repository's main branch, grant auth key write permission and authorise `tag:ci`.

Use the subject format provided by GitHub for your repository.

In Coolify, enable API access and create an API token with Read and Deploy permissions.

### 7. Configure GitHub Actions

Open your GitHub repository and navigate to:

**Settings → Secrets and variables → Actions**

Add the following repository secrets:

| Secret | Description |
|---|---|
| `TS_OAUTH_CLIENT_ID` | Tailscale workload identity client ID |
| `TS_AUDIENCE` | Tailscale workload identity audience |
| `COOLIFY_TOKEN` | Coolify API token |

Add the following repository variables:

| Variable | Description |
|---|---|
| `COOLIFY_URL` | Private HTTPS address of the Coolify dashboard |
| `COOLIFY_APP_UUID` | Coolify application UUID |
| `APP_URL` | Private HTTPS address of the application |
| `DEPLOY_ENABLED` | Set to `true` to enable deployment |
| `API_PORT` | Optional port used during container validation. Defaults to `8080`. |

Example addresses:

```text
COOLIFY_URL=https://host.tailnet.ts.net:8443
APP_URL=https://host.tailnet.ts.net
```

Replace these with your own addresses.

If deployment is not enabled, the pipeline will still build, test and publish the container image.

### 8. Deploy an application

Make a change to the example application and push it to GitHub.

Once the change reaches `main`, the release workflow will:

1. Run automated tests.
2. Build and validate the Docker image.
3. Publish the image to GHCR.
4. Promote the tested image to the stable tag.
5. Trigger deployment through Coolify.
6. Wait for deployment to complete.
7. Verify application health and commit revision.

The workflow fails if deployment verification is unsuccessful.

## Using your own application

Replace the example application with your own project and update the Dockerfile, dependencies and tests accordingly.

The deployment verification expects:

- A `/health` endpoint returning a successful response with `{"status": "healthy"}`.
- A `/` endpoint returning JSON containing the deployed commit in the `revision` field.

Update the validation and deployment workflows if your application uses a different interface.

Additional applications can be hosted by configuring separate Coolify resources, local ports, private HTTPS routes and repository deployment credentials.

## Project status

The pipeline has been tested on a working hosting PC, including automated deployment, deployment verification, multiple applications and unattended server restart.

Deployment has also been tested using a separate GitHub repository on the same hosting infrastructure.

The consolidated host installation scripts are awaiting fresh-hardware validation.

See the [acceptance testing checklist](host/TESTING.md).

## Scope

This project focuses on private, self-hosted application deployment. Automatic rollback, disaster recovery, advanced monitoring and public hosting are outside the current scope.