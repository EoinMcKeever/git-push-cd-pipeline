#!/usr/bin/env bash
set -euo pipefail
source /etc/os-release
[[ "$ID" == ubuntu ]] || { echo 'Ubuntu required'; exit 1; }
[[ "$EUID" != 0 ]] || { echo 'Run as normal Ubuntu user'; exit 1; }
[[ "$(ps -p 1 -o comm=)" == systemd ]] || { echo 'Enable systemd as described in README'; exit 1; }
sudo -v
if command -v docker >/dev/null && ! systemctl cat docker.service >/dev/null 2>&1; then
    echo 'Docker CLI without native Docker service detected. Disable Docker Desktop WSL integration and investigate.'
    exit 1
fi
sudo apt-get update
sudo apt-get install -y curl ca-certificates openssh-server
sudo systemctl enable --now ssh
if command -v docker >/dev/null; then sudo systemctl enable --now docker; fi
if command -v docker >/dev/null &&
    sudo docker container inspect coolify >/dev/null 2>&1; then
    echo 'Existing Coolify container detected; skipping installation.'
elif sudo test -e /data/coolify/source/.env; then
    echo 'Existing Coolify configuration detected; inspect before continuing.'; exit 1
else
    installer=$(mktemp)
    trap 'rm -f "$installer"' EXIT
    curl -fsSL https://cdn.coollabs.io/coolify/install.sh -o "$installer"
    echo 'Installing Docker and Coolify using the official installer.'
    sudo bash "$installer"
fi
sudo systemctl enable --now docker
sudo docker --version
sudo docker compose version
systemctl is-active --quiet docker || {
    echo 'Docker service is not running.'
    exit 1
}

systemctl is-active --quiet ssh || {
    echo 'SSH service is not running.'
    exit 1
}
sudo docker ps
echo 'Verifying Coolify dashboard availability...'
for attempt in {1..60}; do
    if curl --fail --silent --max-time 5 http://127.0.0.1:8000/ >/dev/null; then
        echo 'Coolify responding. Open http://localhost:8000 on Windows.'; exit 0
    fi
    echo "Waiting for Coolify ($attempt/60)"; sleep 5
done
echo 'Coolify unavailable. Run sudo docker logs --tail 100 coolify'; exit 1
