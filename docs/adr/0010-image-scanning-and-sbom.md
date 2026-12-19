# ADR 0010: Scan images with Trivy and publish an SBOM; defer signing

- **Status:** Proposed
- **Date:** 2026-12-19
- **PRD:** [0001](../prd/0001-continuous-delivery.md), F2 and F3

## Context

A published image carries the base system and every Python package. Known
vulnerabilities should block a release when a fix exists, and consumers
should be able to see what an image contains and verify where it came from.

## Decision

- Trivy scans each image in CI. A critical vulnerability with an available
  fix fails the build; others are reported only.
- The build produces an SBOM in SPDX format for each pushed image and
  attaches it to the image in the registry (BuildKit attestation).
- Image signing with cosign is postponed until the repository is public:
  keyless signing records the repository and workflow names in the public
  Rekor transparency log.

## Consequences

- Fixable critical issues cannot reach an environment.
- A blocking issue without a fix does not stop releases, but it stays
  visible in the scan report.
- Until signing is added, the cluster cannot verify an image's origin.

## Alternatives considered

- **Fail on every high or critical issue:** blocks releases on issues nobody
  can fix yet.
- **Signing with a stored key:** records no CI identity, and the upload to the
  public log can be turned off, but adds a private key to protect and rotate.
