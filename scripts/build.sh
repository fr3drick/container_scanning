#!/usr/bin/env bash
# Build the sample images. Set PLATFORM (e.g. linux/arm64) to cross-build.
source "$(dirname "$0")/lib.sh"

for app in ${1:-$APPS}; do
  check_app "$app"
  log "Building $(image_name "$app")"
  # Provenance is off so a push creates a plain image rather than an index,
  # which keeps ECR scan results attached to the tag.
  docker buildx build --load --provenance=false \
    ${PLATFORM:+--platform "$PLATFORM"} \
    -t "$(image_name "$app")" -f "apps/$app/Dockerfile" apps
done
