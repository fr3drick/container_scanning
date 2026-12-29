#!/usr/bin/env bash
# Pass/fail check for one image: fails on HIGH/CRITICAL issues that have a fix,
# and on any embedded secret. Uses the archive written by scan-image.sh.
source "$(dirname "$0")/lib.sh"
app="${1:?usage: gate.sh <app>}"
check_app "$app"
archive=".cache/images/$app.tar"
[ -f "$archive" ] || die "$archive not found; run 'make scan' first"

log "Gate: $app"
trivy image --quiet --input "$archive" --scanners vuln,secret \
  --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1
log "Gate passed: $app"
