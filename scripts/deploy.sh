#!/usr/bin/env bash
# Deploy the policies and sample apps: deploy.sh local|aws
source "$(dirname "$0")/lib.sh"
load_target "${1:-}"
need_cluster

log "Applying policies"
render k8s/policies | kubectl apply -f -
existing="$(kubectl -n scanlab get deployments -o name 2>/dev/null || true)"
log "Applying sample apps"
render "k8s/overlays/$TARGET" | kubectl apply -f -
# Local tags can be reused, so restart existing apps to pick up a re-pushed image.
if [ "$TARGET" = local ] && [ -n "$existing" ]; then
  kubectl -n scanlab rollout restart deployment
fi
kubectl -n scanlab rollout status deployment --timeout=180s
