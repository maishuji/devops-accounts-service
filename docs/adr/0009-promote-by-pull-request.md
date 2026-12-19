# ADR 0009: Update dev automatically, promote to prod by pull request

- **Status:** Proposed
- **Date:** 2026-12-19
- **PRD:** [0001](../prd/0001-continuous-delivery.md), F6 and F7

## Context

With GitOps, deploying a version means changing its tag in Git. Someone or
something must write that change for each environment.

## Decision

- **dev:** after pushing an image, CI commits the new tag to the `dev`
  overlay on `main`. Commits made with the GitHub token do not start new
  workflow runs, so there is no loop.
- **prod:** a manually started workflow opens a pull request that copies the
  current `dev` tag to the `prod` overlay. Merging it is the release decision.

## Consequences

- `dev` always runs the latest `main`; `prod` changes only after review.
- The history of `main` contains bot commits for `dev`. They are small and
  clearly named.
- If `main` is later protected against direct pushes, the `dev` update must
  become a pull request merged automatically.

## Alternatives considered

- **Argo CD Image Updater:** watches the registry and updates tags itself,
  but is one more component and hides the change from the pull request flow.
- **Separate configuration repository:** cleaner separation of code and
  deployment, but two repositories are harder to follow in a showcase.
- **Promote by Git tag or release:** possible, but a pull request shows the
  exact change and can be reviewed and reverted like any other.
