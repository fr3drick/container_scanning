#!/usr/bin/env bash
# Scan images with Trivy and Grype, and write an SBOM with Syft.
#   scan-image.sh                 both sample apps, results in reports/<app>/
#   scan-image.sh vulnerable      one sample app
#   scan-image.sh --any <image>   any image, results in reports/adhoc/
# Findings do not fail this script; see gate.sh for a pass/fail check.
source "$(dirname "$0")/lib.sh"

scan() {
  local name="$1" image="$2" archive=".cache/images/$1.tar"
  mkdir -p "reports/$name" .cache/images
  log "Exporting $image"
  docker save "$image" -o "$archive"

  log "Trivy: vulnerabilities and secrets"
  trivy image --quiet --input "$archive" --scanners vuln,secret --format json > "reports/$name/trivy.json"
  log "Grype: vulnerabilities"
  grype --quiet "docker-archive:$archive" -o json > "reports/$name/grype.json"
  log "Syft: SBOM (CycloneDX)"
  syft scan --quiet "docker-archive:$archive" -o cyclonedx-json > "reports/$name/sbom.cdx.json"

  jq -r '.Results[]? | .Target as $file | .Secrets[]? | "    secret: \(.Title) in \($file)"' "reports/$name/trivy.json"
}

if [ "${1:-}" = "--any" ]; then
  image="${2:-}"
  [ -n "$image" ] || die "usage: make scan-any IMAGE=<image>"
  docker image inspect "$image" >/dev/null 2>&1 || docker pull --quiet "$image" >/dev/null
  scan adhoc "$image"
  python3 scripts/compare.py adhoc
  exit
fi

for app in ${1:-$APPS}; do
  check_app "$app"
  image="$(image_name "$app")"
  docker image inspect "$image" >/dev/null 2>&1 || die "$image not found; run 'make build'"
  scan "$app" "$image"
done
python3 scripts/compare.py
