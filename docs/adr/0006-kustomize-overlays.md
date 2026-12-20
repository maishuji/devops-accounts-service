# ADR 0006: Describe environments with Kustomize overlays

- **Status:** Accepted
- **Date:** 2026-12-19 (proposed), 2026-12-20 (accepted)
- **PRD:** [0001](../prd/0001-continuous-delivery.md), F4

## Context

The manifests describe one environment, and the image is injected by
replacing `IMAGE_NAME_HERE` with `sed`. Two environments must share most of
their configuration while differing in namespace, replica count and image.

## Decision

Move the manifests to `deploy/base/` and add `deploy/overlays/dev` and
`deploy/overlays/prod`. Each overlay sets its namespace, its replica count
and its image through Kustomize's `images` field. For `prod`, the Argo CD
Application overrides that image with the promoted one
([ADR 0007](0007-gitops-with-argo-cd.md)). CI and Argo CD both deploy an
overlay.

## Consequences

- An environment's differences fit in one short file, easy to review.
- Changes to the base apply to every environment; `prod` receives them only
  through a promotion ([ADR 0007](0007-gitops-with-argo-cd.md)).
- No templating language; Kustomize is built into `kubectl`.
- The `sed` placeholder disappears.

## Alternatives considered

- **Helm chart:** suited to software installed by others with many options,
  but adds a template language for a single service with two environments.
- **One copy of the manifests per environment:** simple but drifts quickly.

## Implementation

Pull request: "feat(deploy): describe environments with Kustomize overlays
(ADR 0006)".

- **Layout:** `deploy/base/` holds the database, the service and its
  Service; the service's image is the placeholder name `accounts`.
  `deploy/overlays/dev` and `deploy/overlays/prod` set the namespace
  (`accounts-dev`, `accounts-prod`), the replica count (2 and 3) and the
  image, with the tag of the last published commit. Neither overlay creates
  its namespace: `make secret` creates it with the database secret, and the
  bootstrap command will do so later
  ([ADR 0008](0008-secrets-outside-git.md)), before Argo CD syncs.
- **One deploy script:** `deploy/deploy.sh OVERLAY [IMAGE]` writes a
  throwaway kustomization on top of the overlay to replace its image (for an
  image built locally or in CI) and, with `NAMESPACE`, its namespace. It
  applies it with `kubectl apply -k` and waits for both rollouts. The
  `sed` placeholder is gone.
- **Users of the script:** `make deploy` (`OVERLAY`, default `dev`), the CI
  `deploy` job (dev overlay with the image it just built), and the Tekton
  deploy task (dev overlay in the pipeline's own namespace, which its
  service account is limited to).
- **Validation:** `make manifests` renders every overlay and checks it with
  kubeconform 0.8.0 in strict mode; CI runs it in the `test` job.

Tested before merge:

- `make manifests`: both overlays render 4 valid resources;
- the deploy script, with `kubectl` replaced by a stub that renders the
  final kustomization: the image override for a CI image and a registry with
  a port, the namespace override, the overlay's own image when no override
  is given, an unknown overlay rejected, no temporary directory left. This
  caught an override that had no effect, because the overlay renames the
  image before the override applies;
- CI on the pull request: the `dev` overlay deployed to kind with the image
  built in the run, followed by the smoke test.

Not run: the Tekton deploy task with the new script, because the local disk
was too full for a test cluster. Its change is the script arguments and the
namespace lookup. Deploying the published image without an override is not
tested either: it needs a pull secret referenced by the pods, which comes
with [ADR 0008](0008-secrets-outside-git.md).

