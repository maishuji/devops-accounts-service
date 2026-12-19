# ADR 0005: Publish images to GitHub Container Registry, tagged by commit

- **Status:** Proposed
- **Date:** 2026-12-19
- **PRD:** [0001](../prd/0001-continuous-delivery.md), F1

## Context

Images are built in CI and then discarded. A deployment needs an image that
outlives the build, that anyone can map back to its source, and that never
changes once published.

## Decision

- On push to `main`, CI pushes `ghcr.io/maishuji/devops-accounts-service`
  with the GitHub token, so no registry credential is stored.
- The tag is the full commit SHA. Deployments refer to that tag; no
  environment uses `latest`.
- Pull requests build the image but do not push it.

## Consequences

- Every running pod can be traced to one commit.
- GHCR tags can be overwritten, so CI skips the push when the tag already
  exists (for example when a run is retried). A rollback then restores
  exactly the previous image.
- The package starts private. Until it is made public, the cluster needs a
  read-only pull token (see [ADR 0008](0008-secrets-outside-git.md)).
- Old images accumulate; a retention rule can be added later.

## Alternatives considered

- **Docker Hub:** needs a separate account and token, and has pull limits.
- **Semantic version tags:** meaningful for libraries, but this service has no
  public release cycle; a SHA is unambiguous and automatic.
- **`latest` tag:** the running version would depend on when a pod restarted.
