#!/usr/bin/env bash
# Collect in-cluster results from Trivy Operator and Kyverno: cluster-reports.sh local|aws
source "$(dirname "$0")/lib.sh"
load_target "${1:-}"
need_cluster

for app in $APPS; do
  # Reports are named after the current ReplicaSet, which changes on each rollout.
  revision="$(kubectl -n scanlab get deployment "$app-app" -o jsonpath='{.metadata.annotations.deployment\.kubernetes\.io/revision}')"
  replicaset="$(kubectl -n scanlab get replicaset -l "app.kubernetes.io/name=$app-app" -o json \
    | jq -r --arg rev "$revision" '.items[] | select(.metadata.annotations["deployment.kubernetes.io/revision"] == $rev) | .metadata.name')"
  mkdir -p "reports/$app"
  log "Waiting for Trivy Operator to scan $app-app (up to 10 minutes)"
  report=""
  for _ in $(seq 1 120); do
    report="$(kubectl -n scanlab get vulnerabilityreports \
      -l "trivy-operator.resource.name=$replicaset" -o json | jq '.items[0] // empty')"
    [ -n "$report" ] && break
    sleep 5
  done
  [ -n "$report" ] || die "no report yet; check 'KUBECONFIG=$KUBECONFIG kubectl -n trivy-system logs deploy/trivy-operator'"
  echo "$report" > "reports/$app/operator.json"
done

log "Trivy Operator: vulnerabilities, secrets and configuration"
kubectl -n scanlab get vulnerabilityreports,exposedsecretreports,configauditreports -o wide
log "Kyverno: policy results"
kubectl -n scanlab get policyreports -o json | jq -r '
  ["RESOURCE", "POLICY", "RESULT"],
  (.items[] | select(.scope.kind == "Deployment") | "\(.scope.kind)/\(.scope.name)" as $r | .results[]? | [$r, .policy, .result])
  | @tsv' | column -t
python3 scripts/compare.py
