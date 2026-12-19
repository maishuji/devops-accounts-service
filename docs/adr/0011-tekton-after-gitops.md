# ADR 0011: Turn Tekton into an in-cluster check pipeline

- **Status:** Proposed, needs the owner's decision
- **Date:** 2026-12-19
- **PRD:** [0001](../prd/0001-continuous-delivery.md), open question 1

## Context

Once GitHub Actions publishes images and Argo CD deploys them, the Tekton
pipeline's build-and-deploy path conflicts with the other decisions:

- Pushing to GHCR from the cluster needs a write credential there, while
  [ADR 0008](0008-secrets-outside-git.md) allows only read-only ones.
- Its images would skip the Trivy scan and the SBOM
  ([ADR 0010](0010-image-scanning-and-sbom.md)).
- It could publish the same commit tag as CI, breaking
  [ADR 0005](0005-publish-images-to-ghcr.md).
- Its deploy task overlaps with Argo CD.

## Decision

Keep Tekton as a check pipeline that runs inside the cluster: clone, lint,
test and build the image, without pushing or deploying. It shows that the
project builds with Kubernetes-native tools and without GitHub's runners,
but it publishes nothing.

## Consequences

- One path publishes (GitHub Actions) and one deploys (Argo CD).
- No write credential in the cluster.
- The Tekton pipeline duplicates CI checks, which must be kept in sync.
- It stays manual unless Tekton Triggers is added.

## Alternatives considered

- **Retire Tekton:** simplest and removes the duplication, but also the only
  Kubernetes-native pipeline in the repository.
- **Full second build path:** Tekton pushes to GHCR with its own scan and SBOM
  and a distinct tag prefix. Needs a write credential in the cluster and
  duplicates the publishing logic.
- **Make Tekton the main CI:** needs Tekton Triggers and a public endpoint for
  GitHub webhooks, which a local cluster does not have.
