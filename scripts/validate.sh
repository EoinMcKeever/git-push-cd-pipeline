
#!/usr/bin/env bash

set -euo pipefail

API_PORT="${API_PORT:-8080}"
APP_REVISION="${APP_REVISION:-unknown}"

export API_PORT APP_REVISION

cleanup() {
    local exit_code=$?

    trap - EXIT

    if [ "$exit_code" -ne 0 ]; then
        echo "Validation failed. Displaying container logs."
        docker compose logs || true
    fi

    echo "Cleaning up containers"
    docker compose down || {
        echo "Container cleanup failed" >&2
        if [ "$exit_code" -eq 0 ]; then
            exit_code=1
        fi
    }

    exit "$exit_code"
}

trap cleanup EXIT

echo "Starting application validation"
echo "API port: $API_PORT"
echo "Application revision: $APP_REVISION"

echo "Running Python tests"
python -m pytest -v

echo "Validating Docker Compose configuration"
docker compose config --quiet

echo "Building Docker image"
docker compose build api

echo "Starting application"
docker compose up -d --no-build --wait --wait-timeout 60

echo "Testing external HTTP endpoint"
curl --fail --show-error "http://127.0.0.1:${API_PORT}/health"
echo

echo "Testing internal HTTP endpoint"
docker compose exec -T api curl -fsS http://localhost:8000/health
echo

echo "Capturing validated Docker image"

IMAGE_ID=$(docker compose images -q api)

if [ -z "$IMAGE_ID" ]; then
    echo "Unable to identify validated Docker image" >&2
    exit 1
fi

echo "Validated image: $IMAGE_ID"

if [ -n "${GITHUB_ENV:-}" ]; then
    echo "VALIDATED_IMAGE_ID=$IMAGE_ID" >> "$GITHUB_ENV"
fi

echo "Application validation successful"
