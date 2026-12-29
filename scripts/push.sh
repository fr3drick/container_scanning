#!/usr/bin/env bash
# Push the sample images: push.sh local|aws
source "$(dirname "$0")/lib.sh"
load_target "${1:-}"

if [ "$TARGET" = aws ]; then
  want="$(terraform -chdir=terraform/envs/aws output -raw image_platform)"
  aws ecr get-login-password --region "$AWS_REGION" \
    | docker login --username AWS --password-stdin "$PUSH_REGISTRY" >/dev/null
fi

for app in $APPS; do
  image="$(image_name "$app")"
  if [ "$TARGET" = aws ]; then
    have="$(docker image inspect "$image" --format '{{.Os}}/{{.Architecture}}')"
    [ "$have" = "$want" ] || die "$image is $have but the nodes need $want; run 'make build PLATFORM=$want'"
    if aws ecr describe-images --repository-name "$PROJECT/$app-app" --image-ids "imageTag=$TAG" >/dev/null 2>&1; then
      log "$image is already in ECR and tags are immutable; use a new TAG (e.g. TAG=v2) to push changes"
      continue
    fi
  fi
  log "Pushing $PUSH_REGISTRY/$image"
  docker tag "$image" "$PUSH_REGISTRY/$image"
  docker push --quiet "$PUSH_REGISTRY/$image"
done
