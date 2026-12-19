# ADR 0009: Update dev automatically, promote to prod by pull request

- **Status:** Proposed
- **Date:** 2026-12-19
- **PRD:** [0001](../prd/0001-continuous-delivery.md), F6 and F7

## Context

With GitOps, deploying a version means changing Git. Something must write
that change for each environment, without loops, races or unreviewed
changes to `prod`.

## Decision

**dev, automatic.** After the image of a `main` commit is pushed, a CI job
commits its tag to `deploy/overlays/dev`.

- The job runs in a concurrency group, so updates are applied one at a time.
- It rebases and retries if `main` moved, and skips the update if the
  current tag already belongs to a newer commit, so an older run never
  overwrites a newer tag.
- Commits made with the GitHub token do not start new workflow runs, so
  there is no loop.

**prod, by pull request.** A manually started workflow opens a pull request
that sets, in `deploy/argocd/prod.yaml`, the commit and image currently
running in `dev` ([ADR 0007](0007-gitops-with-argo-cd.md)).

- The workflow renders the `prod` manifests with Kustomize before opening
  the pull request, because pull requests opened with the GitHub token do not
  start the CI workflows.
- Merging the pull request is the release decision. Reverting it is the
  rollback.

**Permissions.** Each job gets only what it needs: `packages: write` to push
images, `contents: write` for the `dev` commit, `pull-requests: write` for
the promotion. The repository setting that allows GitHub Actions to create
pull requests must be on.

## Consequences

- `dev` always runs the latest `main`; `prod` changes only through a
  promotion pull request.
- The history of `main` contains bot commits for `dev`, small and clearly
  named.
- Required reviews cannot be enforced while the repository is private on a
  free plan; until it is public, review is a convention.
- If `main` is later protected against direct pushes, the `dev` update must
  become a pull request merged automatically.

## Alternatives considered

- **Argo CD Image Updater:** watches the registry and updates tags itself,
  but is one more component and hides the change from the pull request flow.
- **A personal token or GitHub App for the promotion pull request:** would
  start CI on it, but adds a stored credential; rendering the manifests in
  the promotion workflow gives the same check.
- **Separate configuration repository:** cleaner separation of code and
  deployment, but two repositories are harder to follow in a showcase.
