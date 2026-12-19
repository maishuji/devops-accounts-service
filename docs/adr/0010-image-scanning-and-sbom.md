# ADR 0010: Scan images with Trivy and attach an SBOM; defer signing

- **Status:** Accepted
- **Date:** 2026-12-19 (proposed), 2026-12-19 (accepted)
- **PRD:** [0001](../prd/0001-continuous-delivery.md), F2 and F3

## Context

A published image carries the base system and every Python package. Known
vulnerabilities should block a release when a fix exists, and consumers
should be able to see what an image contains and verify where it came from.

Images are published as the exact image that passed the smoke test
([ADR 0005](0005-publish-images-to-ghcr.md)): it is saved, loaded in another
job and pushed with `docker push`. Anything produced by the build itself,
such as BuildKit attestations, does not survive that path.

## Decision

- Trivy scans the tested image in the `publish` job, before the push, on
  pull requests as well as on `main`.
- A critical vulnerability with an available fix fails the job, so nothing
  is published. Every other finding is reported in the run summary.
- Trivy also produces an SBOM in SPDX format from the same image. It is
  kept with each run, and on `main` it is attached to the published image in
  the registry as an OCI referrer, with ORAS.
- Image signing with cosign is postponed until the repository is public:
  keyless signing records the repository and workflow names in the public
  Rekor transparency log.

## Consequences

- Fixable critical issues cannot reach an environment.
- A blocking issue without a fix does not stop releases, but it stays
  visible in the scan report.
- The SBOM describes exactly the published image, because both come from the
  same archive.
- Until signing is added, the cluster cannot verify an image's origin.

## Alternatives considered

- **Fail on every high or critical issue:** blocks releases on issues nobody
  can fix yet.
- **SBOM as a BuildKit attestation:** attached by the build, but it would
  require rebuilding at push time, so the published image would no longer be
  the tested one.
- **Signing with a stored key:** records no CI identity, and the upload to the
  public log can be turned off, but adds a private key to protect and rotate.

## Implementation

Pull request: "ci: scan images and attach an SBOM (ADR 0010)".

- **Where:** the `publish` job of `.github/workflows/ci.yaml`, between loading
  the tested image and pushing it. Trivy 0.77.0 runs from its official image
  through `.github/scripts/trivy.sh`, on the same `image.tar.gz` archive
  that is published. Its vulnerability database is cached between runs.
- **Report:** the run summary shows a table of findings by severity, with
  and without an available fix. The full JSON report and the SBOM are kept
  as the `sbom` artifact of each run.
- **Gate:** `--severity CRITICAL --ignore-unfixed --exit-code 1`.
- **SBOM on the image:** after a push, ORAS 1.5.0 attaches
  `sbom.spdx.json` to the image digest, with the artifact type
  `application/spdx+json`. It is attached only when the push happened, so a
  retried run does not add duplicates.
- **Findings fixed while implementing:** the first scan reported `uv` and an
  old `setuptools` bundled inside `pip`, both shipped in the runtime image
  without being used. The Dockerfile now mounts `uv` only during the
  dependency install and removes `pip`. The image went from 215 MB to
  175 MB, and the only remaining findings are Debian packages without a fix.

Tested before merge: the three scan steps on the built image, locally and
on the pull request (report, passing gate, SPDX SBOM listing 104 packages); the gate failing with exit code 1 on
an older image with a fixable critical issue (zlib, CVE-2022-37434); ORAS
attaching the SBOM to an image in a local registry and finding it again with
`oras discover`; the new Dockerfile built with Docker and with Buildah. The
attachment to GHCR itself runs only on `main` and is checked after merge.
