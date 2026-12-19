
#!/usr/bin/env bash

set -euo pipefail

DRY_RUN="${DRY_RUN:-false}"

case "$DRY_RUN" in
    true|false) ;;
    *)
        echo "DRY_RUN must be true or false" >&2
        exit 1
        ;;
esac

: "${IMAGE_NAME:?Missing image name}"
: "${IMAGE_TAG:?Missing image tag}"
: "${VALIDATED_IMAGE_ID:?Missing validated image ID}"

echo "Preparing Docker image for publication"
echo "Image name: $IMAGE_NAME"
echo "Image tag: $IMAGE_TAG"
echo "Validated image ID: $VALIDATED_IMAGE_ID"

echo "Verifying Docker image exists"

docker image inspect "$VALIDATED_IMAGE_ID" > /dev/null

echo "Tagging validated Docker image"

docker tag "$VALIDATED_IMAGE_ID" "$IMAGE_NAME:$IMAGE_TAG"

echo "Image ready for publication: $IMAGE_NAME:$IMAGE_TAG"

if [ "$DRY_RUN" = "true" ]; then
    echo "Dry run enabled. Skipping authentication and publication."
    exit 0
fi

: "${GHCR_TOKEN:?Missing GHCR token}"
: "${GITHUB_ACTOR:?Missing GitHub username}"

echo "Authenticating with GHCR"

printf '%s\n' "$GHCR_TOKEN" | docker login ghcr.io \
    --username "$GITHUB_ACTOR" \
    --password-stdin

echo "Publishing Docker image"

docker push "$IMAGE_NAME:$IMAGE_TAG"

echo "Successfully published: $IMAGE_NAME:$IMAGE_TAG"
