# ADR 0004: Keep Tekton tasks in the repository

- **Status:** Accepted (retroactive, implemented in pull request #1)
- **Date:** 2026-12-19

## Context

The original pipeline used catalog tasks (`git-clone`, `flake8`, `buildah`,
`openshift-client`) that had to be installed in the cluster first, two of
them as cluster-wide `ClusterTask` objects, which Tekton has since removed.

## Decision

Write the four tasks (clone, check, build, deploy) in `tekton/tasks.yaml`,
each a short script on a pinned image.

## Consequences

- The pipeline runs on any cluster with Tekton installed, with nothing else
  to install, and its full behavior is visible in one file.
- Updating a step means editing this repository instead of bumping a
  catalog version.

## Alternatives considered

- **Tekton catalog or Artifact Hub tasks:** more features, but an external
  dependency whose versions must be tracked separately.
