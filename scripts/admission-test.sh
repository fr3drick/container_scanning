#!/usr/bin/env bash
# Check that Kyverno admits and blocks the right things: admission-test.sh local|aws
# Uses server-side dry runs, so nothing is created.
source "$(dirname "$0")/lib.sh"
load_target "${1:-}"
need_cluster
failed=0

for file in k8s/admission-tests/*.yaml; do
  name="$(basename "$file" .yaml)"
  expect="$(sed -n 's/^# expect: //p' "$file")"
  status=0
  output="$(sed -e "s|IMAGE_REGISTRY|$CLUSTER_REGISTRY|g" -e "s|IMAGE_TAG|$TAG|g" "$file" \
    | kubectl apply --dry-run=server -f - 2>&1)" || status=$?

  # A denial only counts if the expected policy is the one that caused it.
  if [ "$expect" = allow ] && [ "$status" -eq 0 ]; then
    echo "PASS  $name: admitted"
  elif [ "$expect" != allow ] && [ "$status" -ne 0 ] && grep -q "$expect" <<<"$output"; then
    echo "PASS  $name: blocked by $expect"
  else
    echo "FAIL  $name: expected $expect, got:"
    echo "$output" | sed 's/^/        /'
    failed=1
  fi
done
exit $failed
