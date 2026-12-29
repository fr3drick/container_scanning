#!/usr/bin/env bash
# Shared helpers. Source this file; do not run it. Compatible with bash 3.2 (macOS).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
# shellcheck source=versions.env
source "$ROOT/scripts/versions.env"

APPS="vulnerable hardened"
PROJECT="scanlab"
TAG="${TAG:-v1}"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

check_app() {
  case " $APPS " in *" $1 "*) ;; *) die "unknown app '$1' (expected one of: $APPS)" ;; esac
}

image_name() { echo "$PROJECT/$1-app:$TAG"; }

# Run a scanner from its digest-pinned container, with only the repo mounted.
# The Docker socket is deliberately not mounted: a compromised scanner with the
# socket would own the host. Images are passed in as saved archives instead.
# SCANNER=local uses the binaries on your PATH.
run_scanner() {
  local tool="$1" image="$2"; shift 2
  mkdir -p .cache/trivy .cache/grype .cache/tmp
  if [ "${SCANNER:-container}" = "local" ]; then
    TRIVY_CACHE_DIR="$ROOT/.cache/trivy" GRYPE_DB_CACHE_DIR="$ROOT/.cache/grype" "$tool" "$@"
    return
  fi
  docker image inspect "$image" >/dev/null 2>&1 || docker pull --quiet "$image" >/dev/null
  docker run --rm --user "$(id -u):$(id -g)" \
    --cap-drop ALL --security-opt no-new-privileges \
    -v "$ROOT:/work:ro" -v "$ROOT/.cache:/work/.cache" -w /work \
    -e HOME=/work/.cache/tmp -e TMPDIR=/work/.cache/tmp \
    -e TRIVY_CACHE_DIR=/work/.cache/trivy -e GRYPE_DB_CACHE_DIR=/work/.cache/grype \
    -e GRYPE_CHECK_FOR_APP_UPDATE=false -e SYFT_CHECK_FOR_APP_UPDATE=false \
    "$image" "$@"
}
trivy() { run_scanner trivy "$TRIVY_IMAGE" "$@"; }
grype() { run_scanner grype "$GRYPE_IMAGE" "$@"; }
syft()  { run_scanner syft "$SYFT_IMAGE" "$@"; }

# Set the registry and kubeconfig for "local" or "aws". The lab keeps its own
# kubeconfigs, so it never touches ~/.kube/config or your current context.
load_target() {
  TARGET="${1:-}"
  case "$TARGET" in
    local)
      PUSH_REGISTRY="localhost:5001"
      CLUSTER_REGISTRY="scanlab-registry:5000" # same registry, as seen in-cluster
      ;;
    aws)
      PUSH_REGISTRY="$(terraform -chdir=terraform/envs/aws output -raw registry)" \
        || die "no AWS outputs found; run 'make aws-up' first"
      AWS_REGION="$(terraform -chdir=terraform/envs/aws output -raw region)"
      CLUSTER_REGISTRY="$PUSH_REGISTRY"
      export AWS_REGION
      ;;
    *) die "target must be 'local' or 'aws'" ;;
  esac
  export KUBECONFIG="$ROOT/.kube/$TARGET.yaml"
}

need_cluster() {
  [ -f "$KUBECONFIG" ] || die "no kubeconfig for '$TARGET'; run 'make $TARGET-up' first"
}

# Render a kustomization, filling in the registry and tag for this target.
render() {
  kubectl kustomize "$1" | sed -e "s|IMAGE_REGISTRY|$CLUSTER_REGISTRY|g" -e "s|IMAGE_TAG|$TAG|g"
}
