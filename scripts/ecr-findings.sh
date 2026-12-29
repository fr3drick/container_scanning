#!/usr/bin/env bash
# Download ECR scan results for the pushed images into reports/<app>/ecr.json.
source "$(dirname "$0")/lib.sh"
load_target aws

for app in $APPS; do
  repo="$PROJECT/$app-app"
  mkdir -p "reports/$app"
  rm -f "reports/$app/ecr.json"
  log "Waiting for the ECR scan of $repo:$TAG"
  status=""
  for _ in $(seq 1 60); do
    # ScanNotFoundException is normal for a short while after a push.
    status="$(aws ecr describe-image-scan-findings --repository-name "$repo" --image-id "imageTag=$TAG" \
      --max-items 1 --query 'imageScanStatus.status' --output text 2>/dev/null | head -1 || true)"
    case "$status" in COMPLETE|ACTIVE|FAILED|UNSUPPORTED_IMAGE) break ;; esac
    sleep 5
  done
  case "$status" in
    COMPLETE|ACTIVE)
      aws ecr describe-image-scan-findings --repository-name "$repo" --image-id "imageTag=$TAG" \
        --output json > "reports/$app/ecr.json" ;;
    *) log "No ECR results for $repo:$TAG (status: ${status:-none}); leaving it out of the comparison" ;;
  esac
done
python3 scripts/compare.py
