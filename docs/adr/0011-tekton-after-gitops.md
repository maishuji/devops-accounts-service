# ADR 0011: Keep Tekton as the in-cluster build path

- **Status:** Proposed, needs the owner's decision
- **Date:** 2026-12-19
- **PRD:** [0001](../prd/0001-continuous-delivery.md), open question 1

## Context

Once Argo CD deploys and GitHub Actions builds, the Tekton pipeline's deploy
step overlaps with Argo CD. Two delivery paths that both deploy are
confusing and can conflict over the same resources.

## Decision

Keep Tekton for what it does differently: building inside the cluster,
without GitHub's runners. Its deploy task is removed; the pipeline ends by
pushing the image, and deployment stays with Argo CD.

## Consequences

- One deployment path (Argo CD), two interchangeable build paths.
- The repository still shows a Kubernetes-native pipeline.
- The Tekton path stays manual unless Tekton Triggers is added.

## Alternatives considered

- **Retire Tekton:** simplest; removes duplicated logic but also the only
  in-cluster build example.
- **Make Tekton the main CI:** needs Tekton Triggers and a public endpoint for
  GitHub webhooks, which a local cluster does not have.
