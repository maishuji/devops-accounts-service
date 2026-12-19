# ADR 0008: Create secrets at bootstrap, outside Git

- **Status:** Proposed
- **Date:** 2026-12-19
- **PRD:** [0001](../prd/0001-continuous-delivery.md), N3

## Context

GitOps puts the whole desired state in Git, but secret values must not be
there. Three secrets are needed: the database credentials per environment,
the image pull token, and Argo CD's read access to the repository while it is
private.

## Decision

The bootstrap command creates them in the cluster: random database
passwords per environment, and the two read-only tokens taken from the
environment of the person running it. Manifests only reference secrets by
name, so Argo CD never stores or displays their values.

## Consequences

- No secret value, even encrypted, is in Git.
- Recreating a cluster requires running the bootstrap command again.
- Rotating a secret is a manual step, documented in the runbook.

## Alternatives considered

- **Sealed Secrets:** encrypted secrets in Git, decrypted in the cluster.
  Fully declarative, but the encryption key becomes one more thing to back up.
- **External Secrets Operator with a vault:** the production standard, but
  needs a secret store that does not exist here. A good follow-up on a real
  cluster.
