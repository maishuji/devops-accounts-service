#!/usr/bin/env bash
# Runs Trivy on image.tar.gz in the current directory, with its database cached
# in .trivy-cache/. Only vulnerabilities are scanned, so the report and the
# gate count the same findings. Extra arguments are passed to "trivy image".
set -euo pipefail

exec docker run --rm --user "$(id -u):$(id -g)" \
  -v "$PWD:/work" -w /work \
  aquasec/trivy:0.77.0 image --quiet --cache-dir /work/.trivy-cache \
  --scanners vuln --input image.tar.gz "$@"
