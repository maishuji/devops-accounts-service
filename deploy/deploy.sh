#!/bin/sh
# Deploys an environment overlay to the current cluster:
#   deploy/deploy.sh OVERLAY [IMAGE]
# IMAGE replaces the overlay's image, for example a locally built image in CI.
# NAMESPACE, if set, replaces the overlay's namespace.
set -eu

overlay=${1:?usage: deploy/deploy.sh OVERLAY [IMAGE]}
image=${2:-}
cd "$(dirname "$0")"
test -f "overlays/$overlay/kustomization.yaml" || { echo "unknown overlay: $overlay" >&2; exit 1; }
# First value of a "key: value" line in the overlay, without trailing comment.
field() {
  sed -n "s/^ *$1: *\([^ #]*\).*/\1/p" "overlays/$overlay/kustomization.yaml" | head -n 1
}
namespace=${NAMESPACE:-$(field namespace)}
# The overlay renames the "accounts" image, so an override must use that name.
current=$(field newName)
current=${current:-accounts}

# Overrides go in a throwaway kustomization layered on top of the overlay.
render=$(mktemp -d .render.XXXXXX)
trap 'rm -rf "$render"' EXIT
trap 'exit 130' INT TERM
{
  echo "resources: [../overlays/$overlay]"
  echo "namespace: $namespace"
  if [ -n "$image" ]; then
    case "${image##*/}" in
      *:*) name=${image%:*}; tag=${image##*:} ;;
      *) name=$image; tag=latest ;;
    esac
    echo "images: [{name: \"$current\", newName: \"$name\", newTag: \"$tag\"}]"
  fi
} > "$render/kustomization.yaml"

kubectl apply -k "$render"
kubectl -n "$namespace" rollout status deployment/postgresql --timeout=120s
kubectl -n "$namespace" rollout status deployment/accounts --timeout=180s
