#!/bin/sh
# Deploys the given image and the demo database to the current namespace.
set -eu

image=${1:?usage: deploy/deploy.sh IMAGE}
kubectl apply -f deploy/postgres.yaml
kubectl rollout status deployment/postgresql --timeout=120s
sed "s|IMAGE_NAME_HERE|$image|" deploy/deployment.yaml | kubectl apply -f -
kubectl apply -f deploy/service.yaml
kubectl rollout status deployment/accounts --timeout=180s
