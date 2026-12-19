# ADR 0006: Describe environments with Kustomize overlays

- **Status:** Proposed
- **Date:** 2026-12-19
- **PRD:** [0001](../prd/0001-continuous-delivery.md), F4

## Context

The manifests describe one environment, and the image is injected by
replacing `IMAGE_NAME_HERE` with `sed`. Two environments must share most of
their configuration while differing in namespace, replica count and image.

## Decision

Move the manifests to `deploy/base/` and add `deploy/overlays/dev` and
`deploy/overlays/prod`. Each overlay sets its namespace, its replica count
and its image tag through Kustomize's `images` field. CI, Tekton and Argo CD
all deploy an overlay.

## Consequences

- An environment's differences fit in one short file, easy to review.
- Promotion becomes a one-line change of the image tag in `prod`.
- No templating language; Kustomize is built into `kubectl`.
- The `sed` placeholder disappears.

## Alternatives considered

- **Helm chart:** suited to software installed by others with many options,
  but adds a template language for a single service with two environments.
- **One copy of the manifests per environment:** simple but drifts quickly.
