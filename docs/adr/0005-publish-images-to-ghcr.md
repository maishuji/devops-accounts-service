# ADR 0005: Publish images to GitHub Container Registry, tagged by commit

- **Status:** Accepted
- **Date:** 2026-12-19 (proposed), 2026-12-19 (accepted)
- **PRD:** [0001](../prd/0001-continuous-delivery.md), F1

## Context

Images are built in CI and then discarded. A deployment needs an image that
outlives the build, that anyone can map back to its source, and that never
changes once published.

## Decision

- On push to `main`, CI pushes `ghcr.io/maishuji/devops-accounts-service`
  with the GitHub token, so no registry credential is stored.
- The tag is the full commit SHA. Deployments refer to that tag; no
  environment uses `latest`.
- Pull requests build the image but do not push it.

## Consequences

- Every running pod can be traced to one commit.
- GHCR tags can be overwritten, so CI skips the push when the tag already
  exists (for example when a run is retried). A rollback then restores
  exactly the previous image.
- The package starts private. Until it is made public, the cluster needs a
  read-only pull token (see [ADR 0008](0008-secrets-outside-git.md)).
- Old images accumulate; a retention rule can be added later.

## Alternatives considered

- **Docker Hub:** needs a separate account and token, and has pull limits.
- **Semantic version tags:** meaningful for libraries, but this service has no
  public release cycle; a SHA is unambiguous and automatic.
- **`latest` tag:** the running version would depend on when a pod restarted.

## Implementation

Pull request: "ci: publish tested images to GHCR (ADR 0005)".

- **Same image as tested.** The `deploy` job builds the image, deploys it
  to the temporary kind cluster and runs the smoke test. It then saves that
  image as a workflow artifact. The `publish` job loads it, so the published
  image is the one that passed the smoke test (same image ID), not a rebuild.
- **Traceability.** The image carries the standard OCI labels `source`
  (which also links the package to this repository on GitHub), `licenses`
  and `revision`. The `publish` job checks that `revision` equals the commit
  being published before pushing.
- **Least privilege.** The workflow defaults to read-only access. Only the
  `publish` job gets `packages: write`, and it logs in with the workflow's
  own token; no registry credential is stored.
- **No overwrite.** If the tag already exists, for example when a run is
  retried, the job leaves it untouched and says so in the run summary. The
  push happens only when the registry answers that the tag does not exist;
  any other error fails the job. Before the first push, GHCR answers
  "denied" because the package does not exist yet; this answer is accepted
  too, since a real permission problem would also make the push fail. GHCR has no immutable tags and the check
  and the push are two steps, so this is a safeguard, not a guarantee.
- **Robust steps.** Every step runs in `bash` with `pipefail`, so a failed
  `docker save` cannot upload an empty archive.
- **Pull requests** run the `publish` job up to the push: the artifact is
  loaded, tagged and its revision checked, but nothing is pushed.

Tested on the pull request: lint, unit tests, deployment and smoke test on
kind, and the `publish` job without the push. The push itself only runs on
`main`; it is checked on the first run after merge.

