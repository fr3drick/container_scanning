#!/usr/bin/env bash
# Convert an image's Trivy results to SARIF for GitHub code scanning: sarif.sh <app>
source "$(dirname "$0")/lib.sh"
app="${1:?usage: sarif.sh <app>}"
check_app "$app"
trivy convert --quiet --format sarif "reports/$app/trivy.json" > "reports/$app/trivy.sarif"
