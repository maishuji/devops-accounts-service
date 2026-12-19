# Architecture decision records

| ADR | Decision | Status |
|---|---|---|
| [0001](0001-record-architecture-decisions.md) | Record architecture decisions | Accepted |
| [0002](0002-manage-python-with-uv.md) | Manage Python and dependencies with uv | Accepted (retroactive) |
| [0003](0003-health-checks-over-http.md) | Keep health checks on plain HTTP | Accepted (retroactive) |
| [0004](0004-self-contained-tekton-tasks.md) | Keep Tekton tasks in the repository | Accepted (retroactive) |
| [0005](0005-publish-images-to-ghcr.md) | Publish images to GitHub Container Registry, tagged by commit | Proposed |
| [0006](0006-kustomize-overlays.md) | Describe environments with Kustomize overlays | Proposed |
| [0007](0007-gitops-with-argo-cd.md) | Deploy with GitOps using Argo CD | Proposed |
| [0008](0008-secrets-outside-git.md) | Create secrets at bootstrap, outside Git | Proposed |
| [0009](0009-promote-by-pull-request.md) | Update `dev` automatically, promote to `prod` by pull request | Proposed |
| [0010](0010-image-scanning-and-sbom.md) | Scan images with Trivy and publish an SBOM; defer signing | Proposed |
| [0011](0011-tekton-after-gitops.md) | Turn Tekton into an in-cluster check pipeline | Proposed, needs a decision |

Format: context, decision, consequences, alternatives considered. A
proposed ADR becomes accepted in the pull request that implements it, which
adds an Implementation section. A "retroactive" ADR records a decision
already in the code, so it has no Implementation section.
