# ADR 0007: Deploy with GitOps using Argo CD

- **Status:** Proposed
- **Date:** 2026-12-19
- **PRD:** [0001](../prd/0001-continuous-delivery.md), F5, F8 and F9

## Context

Today a deployment is a command run against a cluster (push model). Nothing
records what runs where, and changes made by hand in the cluster stay
unnoticed. `prod` must change only through a promotion, including when the
shared base manifests change.

## Decision

Install Argo CD in the cluster and declare its Applications in
`deploy/argocd/`:

- A **root** Application tracks `deploy/argocd/` on `main` and creates the
  two environment Applications ("app of apps").
- **dev** tracks `deploy/overlays/dev` on `main`. It syncs automatically,
  prunes removed resources and reverts manual changes (self-heal).
- **prod** tracks `deploy/overlays/prod` at a **pinned commit**
  (`targetRevision`), with the image set in the Application. Changing that
  commit and image is what a promotion does
  ([ADR 0009](0009-promote-by-pull-request.md)). Changes to `main`, including
  to the shared base, reach `prod` only through a promotion. Like `dev`, it
  syncs automatically, prunes and self-heals, so drift is corrected in both
  environments.
- A `PostSync` hook Job runs a smoke test from inside the cluster. In `dev`
  it creates, reads and deletes a test account; in `prod` it is read-only
  (health and list), so no record is written. A failed hook marks the sync
  as failed; there is no automatic rollback.

## Consequences

- Git history is the deployment history, and rollback is `git revert`.
- The cluster pulls from GitHub, so CI needs no cluster credentials and the
  cluster needs no inbound access.
- Argo CD polls Git every three minutes by default, which fits the
  10-minute target.
- The smoke test becomes a Job image calling the service by its cluster
  address, instead of a script using `kubectl port-forward` on the runner.
- Argo CD adds several components to run and upgrade.

## Alternatives considered

- **Flux:** equivalent GitOps model; Argo CD's web interface makes the state
  of each environment easier to show and review.
- **prod tracking `main`:** simpler, but a merged base change would reach
  `prod` without promotion.
- **A `prod` branch:** works, but promotions become merges between branches,
  which are harder to review than a one-file change.
- **Deploy from GitHub Actions with `kubectl`:** CI would need cluster
  credentials and drift would go undetected.
