# ADR 0007: Deploy with GitOps using Argo CD

- **Status:** Proposed
- **Date:** 2026-12-19
- **PRD:** [0001](../prd/0001-continuous-delivery.md), F5 and F8

## Context

Today a deployment is a command run against a cluster (push model). Nothing
records what runs where, and changes made by hand in the cluster stay
unnoticed.

## Decision

Install Argo CD in the cluster, with one Application per environment
pointing at its Kustomize overlay on `main`.

- `dev` syncs automatically, prunes removed resources and reverts manual
  changes (self-heal).
- `prod` also syncs automatically, but its overlay only changes through a
  reviewed promotion pull request ([ADR 0009](0009-promote-by-pull-request.md)).
- A `PostSync` hook Job runs the smoke test; its failure marks the sync as
  failed.
- The Applications are declared in `deploy/argocd/` and applied by the
  bootstrap command.

## Consequences

- Git history is the deployment history, and rollback is `git revert`.
- The cluster pulls from GitHub, so CI needs no cluster credentials and the
  cluster needs no inbound access.
- Argo CD polls Git every three minutes by default, which fits the
  10-minute target.
- Argo CD adds several components to run and upgrade.

## Alternatives considered

- **Flux:** equivalent GitOps model; Argo CD's web interface makes the state
  of each environment easier to show and review.
- **Deploy from GitHub Actions with `kubectl`:** simpler, but CI would need
  cluster credentials and drift would go undetected.
- **Tekton deploy task:** same push model, started by hand today.
