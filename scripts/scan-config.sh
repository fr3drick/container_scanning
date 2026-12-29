#!/usr/bin/env bash
# Scan Dockerfiles, Kubernetes manifests and Terraform for misconfigurations.
#   scan-config.sh           report everything, including the planted problems
#   scan-config.sh --gate    fail on HIGH/CRITICAL outside the vulnerable app
source "$(dirname "$0")/lib.sh"
skip=(--skip-dirs .cache --skip-dirs reports --skip-dirs '**/.terraform')

if [ "${1:-}" = "--gate" ]; then
  trivy config --quiet "${skip[@]}" --skip-dirs apps/vulnerable \
    --skip-files k8s/base/vulnerable-app.yaml --skip-dirs k8s/admission-tests \
    --severity HIGH,CRITICAL --ignorefile .trivyignore.yaml --exit-code 1 .
  log "Config gate passed"
else
  mkdir -p reports
  trivy config --quiet "${skip[@]}" --format json . > reports/config.json
  trivy config --quiet "${skip[@]}" --severity MEDIUM,HIGH,CRITICAL .
  log "Full JSON: reports/config.json"
fi
