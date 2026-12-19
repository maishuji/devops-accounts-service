# PRD 0001: Continuous delivery

- **Status:** Draft, for review
- **Date:** 2026-12-19
- **Related ADRs:** [0005](../adr/0005-publish-images-to-ghcr.md) to
  [0011](../adr/0011-tekton-after-gitops.md)

## Problem

Every pull request is tested and deployed to a throwaway cluster, but nothing
reaches a lasting environment. The Tekton pipeline deploys only when someone
starts it by hand, from a branch, to whatever cluster it runs in. There is no
versioned image, no separation between environments, and no record of what
runs where.

## Goals

1. Every merge to `main` produces a versioned, scanned image.
2. The `dev` environment runs the latest `main` without human action.
3. `prod` changes only through a reviewed pull request (promotion).
4. Git is the single source of truth: what is in Git is what runs, and drift
   is detected and corrected.
5. A bad release is rolled back by reverting a commit.
6. No credential is stored in Git.

## Non-goals

- A paid or public cloud cluster. Environments run in a local kind cluster;
  the design must work unchanged on a managed cluster.
- Canary or blue-green releases (possible follow-up with Argo Rollouts).
- Database migrations, authentication and observability: separate PRDs.

## Users

- **Developer:** merges a change and wants to see it running in `dev`
  without extra steps.
- **Reviewer or release owner:** decides when a version goes to `prod`, sees
  exactly which image it is, and can undo it.
- **Reader of this repository:** wants to understand a realistic GitOps
  setup from a single repository.

## Requirements

### Functional

| ID | Requirement |
|---|---|
| F1 | On push to `main`, CI builds the image and pushes it to GitHub Container Registry, tagged with the full commit SHA. Pull requests build but do not push. |
| F2 | The image is scanned; a critical vulnerability with an available fix fails the build. |
| F3 | An SBOM (list of the image contents) is produced for each pushed image and attached to it. |
| F4 | Manifests are organized as a Kustomize base with `dev` and `prod` overlays, each in its own namespace. |
| F5 | Argo CD deploys each overlay and keeps the cluster in sync with Git: `dev` follows `main`, `prod` follows the commit and image set by the last promotion. |
| F6 | After each push to `main`, CI updates the `dev` image tag in Git. |
| F7 | A manual workflow opens a pull request that sets `prod` to the commit and image currently running in `dev`. |
| F8 | After each sync, a smoke test runs in the cluster and its failure marks the sync as failed: create, read and delete an account in `dev`, read-only checks in `prod`. |
| F9 | One command bootstraps a local cluster with Argo CD, both environments and their database secrets. |
| F10 | Dependabot proposes updates for Python packages, GitHub Actions and base images. |

### Non-functional

| ID | Requirement |
|---|---|
| N1 | Merge to `dev` running in under 10 minutes. |
| N2 | Rollback by `git revert` of a promotion, effective in under 5 minutes. |
| N3 | No secret value in Git; credentials given to the cluster are read-only. |
| N4 | The CI on pull requests stays under 5 minutes. |
| N5 | Every step works the same on a managed Kubernetes cluster, except the bootstrap command. |

## Success measures

- A merged change appears in `dev` with no manual step, and the `dev`
  Application shows the commit SHA of the image.
- A promotion pull request shows the exact image change from `dev` to `prod`.
- Reverting the promotion brings `prod` back to the previous image.
- Deleting a resource by hand in the cluster is reverted by Argo CD.

## Milestones

Each milestone is one pull request, tested before merge. Steps 1 to 7 each
implement one ADR; that pull request marks the ADR as accepted and documents
how it was implemented.

| Step | ADR | Delivers |
|---|---|---|
| 1 | [0005](../adr/0005-publish-images-to-ghcr.md) Images on GHCR | F1 |
| 2 | [0010](../adr/0010-image-scanning-and-sbom.md) Scan and SBOM | F2, F3 |
| 3 | [0006](../adr/0006-kustomize-overlays.md) Kustomize overlays | F4 |
| 4 | [0008](../adr/0008-secrets-outside-git.md) Secrets and bootstrap | F9 (cluster and secrets) |
| 5 | [0007](../adr/0007-gitops-with-argo-cd.md) Argo CD | F5, F8, F9 (Argo CD) |
| 6 | [0009](../adr/0009-promote-by-pull-request.md) Promotion | F6, F7 |
| 7 | [0011](../adr/0011-tekton-after-gitops.md) Role of Tekton | open question 1 |
| 8 | No ADR: Dependabot configuration | F10 |

## Risks and constraints

- **Private repository.** Until the repository is public:
  - the cluster needs a token to pull images. GHCR requires a classic token
    with `read:packages`, which covers all of the owner's packages, not only
    this one;
  - Argo CD needs a read-only deploy key for the repository.

  The bootstrap command creates the credentials in the cluster and never
  commits them. Going public removes both constraints.
- **Protected `main`.** A ruleset requires a pull request for every change
  to `main` and allows only rebase merges. Automated changes, such as the
  `dev` image update, must therefore also go through pull requests;
  [ADR 0009](../adr/0009-promote-by-pull-request.md) is revised accordingly
  in its own step.
- **Local cluster only.** The cluster pulls from GitHub, so no inbound access
  is needed, but environments exist only while the laptop runs.
- **Changes by CI.** Updating the `dev` image tag means CI changes `main`,
  which the ruleset allows only through a pull request; see
  [ADR 0009](../adr/0009-promote-by-pull-request.md).

## Open questions

1. Keep the Tekton pipeline, change its role, or retire it?
   [ADR 0011](../adr/0011-tekton-after-gitops.md) proposes an answer.
2. Sign images with cosign now, or after the repository becomes public?
   Keyless signing writes the repository name to a public log.
