# Accounts service: from commit to Kubernetes

[![CI](https://github.com/maishuji/devops-accounts-service/actions/workflows/ci.yaml/badge.svg)](https://github.com/maishuji/devops-accounts-service/actions/workflows/ci.yaml)

A small REST API for customer accounts, used to build a complete delivery
chain: tests and linting, a container image, Kubernetes manifests, a CI that
deploys to a temporary cluster on every pull request, and a Tekton pipeline
that takes a branch from clone to rollout.

**Stack:** Python 3.14, uv, Flask, SQLAlchemy, PostgreSQL, Docker, GitHub Actions,
Kubernetes, Tekton, Buildah.

## Architecture

### In the cluster

```mermaid
flowchart LR
  client([Client]) -->|"HTTP :8080<br/>(port-forward or in-cluster)"| svc[Service<br/>accounts]
  subgraph app [Deployment accounts: 2 replicas in dev, 3 in prod]
    p1[Pod]
    p2[Pod]
    p3[Pod]
  end
  svc --> p1 & p2 & p3
  p1 & p2 & p3 -->|"SQL :5432"| dbsvc[Service<br/>postgresql]
  dbsvc --> db[(PostgreSQL pod)]
  secret[/Secret postgresql/] -. "name, user, password" .-> app
  secret -.-> db
  kubelet{{Kubelet}} -. "GET /health<br/>readiness and liveness" .-> app
```

The `accounts` Service spreads requests over identical pods. They read
the database credentials from a Kubernetes Secret, which is generated in the
cluster and never stored in Git. There is no Ingress: the service is reached
from inside the cluster or through `kubectl port-forward`.

### Inside a pod

```mermaid
flowchart LR
  req([HTTP request]) --> gunicorn[Gunicorn<br/>WSGI server]
  gunicorn --> flask[Flask app]
  flask --> talisman[Talisman<br/>HTTPS redirect,<br/>security headers]
  flask --> cors[Flask-Cors<br/>CORS headers]
  flask --> routes[routes.py<br/>REST endpoints]
  routes --> models[models.py<br/>Account model]
  models --> sqla[SQLAlchemy] --> psycopg[psycopg] --> pg[(PostgreSQL)]
  routes -. "invalid data,<br/>unknown id" .-> errors[error_handlers.py<br/>JSON errors]
```

| File | Role |
|---|---|
| `service/__init__.py` | Creates the Flask app, applies Talisman and CORS, creates the tables |
| `service/config.py` | Builds the database URL from environment variables |
| `service/routes.py` | REST endpoints and content type check |
| `service/models.py` | `Account` model, validation, database operations |
| `service/common/error_handlers.py` | Turns errors into JSON responses with the right status code |

### Creating an account

```mermaid
sequenceDiagram
  participant C as Client
  participant R as routes.py
  participant E as error_handlers.py
  participant M as Account model
  participant DB as PostgreSQL
  C->>R: POST /accounts
  alt Content-Type is not application/json
    R-->>C: 415 Unsupported Media Type
  else JSON body
    R->>M: deserialize(body)
    alt missing field or invalid date
      M-->>E: DataValidationError
      E-->>C: 400 Bad Request (JSON message)
    else valid
      M->>DB: INSERT
      DB-->>M: new id
      R-->>C: 201 Created, Location: /accounts/<id>
    end
  end
```

## Delivery chain

```mermaid
flowchart TB
  subgraph CI [GitHub Actions]
    direction LR
    dev([Pull request or<br/>push to main]) --> A[ruff and pytest<br/>with PostgreSQL] --> B[docker build] --> C[deploy to a<br/>temporary kind cluster] --> D[smoke test]
    D --> S[Trivy scan<br/>and SBOM]
    S -- "main only" --> P[(GHCR<br/>image:commit<br/>+ SBOM)]
  end
  subgraph CD [Tekton, inside a Kubernetes cluster]
    direction LR
    run([PipelineRun<br/>started by hand]) --> E[clone] --> F[lint] & G[test]
    F & G --> H[Buildah build] --> reg[(Image<br/>registry)] --> I[deploy and wait<br/>for the rollout]
  end
  CI ~~~ CD
```

GitHub Actions checks each change. The image that passed the smoke test is
scanned for known vulnerabilities and described by an SBOM ([ADR
0010](docs/adr/0010-image-scanning-and-sbom.md)). On `main`, it is published
to GitHub Container Registry, tagged with its commit ([ADR
0005](docs/adr/0005-publish-images-to-ghcr.md)), and the SBOM is attached to
it. Tekton runs the same steps inside a cluster and deploys there. Every
Tekton task runs in its own pod and shares the cloned code through a workspace
volume. Both paths, and a local deployment, use the same `deploy/deploy.sh`.
The Tekton pipeline is started by hand for now; no trigger runs it on each
push.

## API

| Method | Path | Result |
|---|---|---|
| `POST` | `/accounts` | Create an account: `201` and its URL in `Location` |
| `GET` | `/accounts` | List accounts |
| `GET` | `/accounts/<id>` | Read an account, `404` if unknown |
| `PUT` | `/accounts/<id>` | Update an account, `404` if unknown |
| `DELETE` | `/accounts/<id>` | Delete an account: `204`, also when it does not exist |
| `GET` | `/health` | Health check for the probes |

Invalid data returns `400` and a wrong content type returns `415`.

## Run it

Tests, with [uv](https://docs.astral.sh/uv/) and Docker (uv installs
Python 3.14 if needed):

```bash
make install db
make lint test
```

On a local [kind](https://kind.sigs.k8s.io) cluster:

```bash
kind create cluster
make build && kind load docker-image accounts:local
make secret deploy smoke   # dev overlay, with the image built above
```

`make deploy` takes `OVERLAY=dev` or `OVERLAY=prod` and replaces the
overlay's image with `IMAGE` (default `accounts:local`). Leave `IMAGE` empty
to deploy the published image the overlay names; while the package is
private, that needs a pull secret referenced by the pods, which the bootstrap
of [ADR 0008](docs/adr/0008-secrets-outside-git.md) will add.

```bash
make manifests             # render and validate every overlay, no cluster needed
```

With Tekton installed in the cluster and the database secret created
in the pipeline's namespace (`make secret NAMESPACE=<that namespace>`), set
the image registry in `tekton/run.yaml`, then:

```bash
kubectl apply -f tekton/rbac.yaml -f tekton/tasks.yaml -f tekton/pipeline.yaml
kubectl create -f tekton/run.yaml
```

## Container images

Each commit on `main` is published as
`ghcr.io/maishuji/devops-accounts-service:<full commit SHA>`. There is no
`latest` tag: a deployment always names the exact commit it runs. While the
package is private (its visibility is set separately from the repository's),
pulling needs a GitHub token with `read:packages`:

```bash
echo "$TOKEN" | docker login ghcr.io -u <github-user> --password-stdin
docker pull ghcr.io/maishuji/devops-accounts-service:<commit>
```

Images published since ADR 0010 have their SBOM attached in the registry. To
list and download it with [ORAS](https://oras.land), after the same login:

```bash
oras discover ghcr.io/maishuji/devops-accounts-service:<commit>
oras pull ghcr.io/maishuji/devops-accounts-service@<sbom digest from discover>
```

The vulnerability summary of each build is on its GitHub Actions run page;
the full report and the SBOM are also kept as the run's `sbom` artifact.
A critical vulnerability with an available fix stops publication.

## Environments

```text
deploy/
├── base/                 shared: API Deployment and Service, demo database
└── overlays/
    ├── dev/              namespace accounts-dev, 2 replicas, image tag
    └── prod/             namespace accounts-prod, 3 replicas, image tag
```

Each overlay is a short Kustomize file listing only what differs from the
base ([ADR 0006](docs/adr/0006-kustomize-overlays.md)). Both name an image
by its commit. CI validates both overlays against the Kubernetes schemas and
deploys `dev` to its temporary cluster.

## Design choices

- **Health checks stay on HTTP.** The API redirects HTTP to HTTPS, but
  Kubernetes probes call the pod directly without TLS, so `/health` is exempt.
- **Small runtime image.** The image contains the service and its
  dependencies only: `uv` is used during the build without being copied in,
  and `pip` is removed. Fewer packages means fewer vulnerabilities to track.
- **Least privilege.** The container runs as a non-root user without Linux
  capabilities. The pipeline's service account can only manage deployments and
  services in its own namespace.
- **No password in Git for deployments.** `make secret` generates the database
  password in the cluster.
- **No external Tekton task.** The four tasks are in this repository, so the
  pipeline does not depend on a catalog.

## Limits

This is a demonstration, not a production service:

- The API has no authentication and allows every CORS origin.
- The demo database has no persistent storage.
- Tables are created at startup; there are no schema migrations.
- The Tekton build step needs a privileged container for Buildah.

## Documentation

Planned work is described in [product requirements](docs/prd/) and each
technical choice in an [architecture decision record](docs/adr/).

## Glossary

| Term | Meaning |
|---|---|
| **ADR** | Architecture decision record: a short document explaining one technical choice and its alternatives |
| **Buildah** | Tool that builds container images without a Docker daemon, so it can run inside a Kubernetes pod |
| **CD (continuous delivery)** | Automatically taking a tested change to a running environment |
| **CI (continuous integration)** | Automatically checking each change (lint, tests, build) before it is merged |
| **Container image** | Packaged application with its runtime and libraries, run identically everywhere |
| **CORS** | Browser rule deciding which other websites may call this API from JavaScript |
| **Coverage** | Share of the code executed by the tests (94% here) |
| **CVE** | Public identifier of a known vulnerability, such as CVE-2022-37434 |
| **Deployment** | Kubernetes object that keeps a given number of identical pods running and replaces them during updates |
| **Flask** | Lightweight Python web framework used for the REST API |
| **GHCR** | GitHub Container Registry: GitHub's registry for container images, at `ghcr.io` |
| **GitHub Actions** | GitHub's automation service; runs the CI workflow in `.github/workflows` |
| **Gunicorn** | Production server that runs the Flask app and handles HTTP connections |
| **Image tag** | Name of one version of an image, after the colon; here the full commit SHA |
| **kind** | "Kubernetes in Docker": a throwaway cluster made of containers, used by the CI |
| **Kubernetes** | Platform that runs containers on a cluster of machines, restarts them and spreads traffic |
| **Kustomize** | Tool built into `kubectl` that combines a base set of manifests with per-environment changes |
| **Lint** | Static check of the code for errors and style issues, done here with ruff |
| **Manifest** | YAML file describing a Kubernetes object, in `deploy/` and `tekton/` |
| **Namespace** | Named partition of a cluster; each environment has its own |
| **ORAS** | Tool that stores and attaches files, such as an SBOM, next to an image in a registry |
| **Overlay** | Kustomize directory that adapts the base for one environment |
| **Pipeline, Task, PipelineRun** | Tekton objects: a Task is a step run in a pod, a Pipeline orders Tasks, a PipelineRun is one execution |
| **Pod** | Smallest unit Kubernetes runs: one or more containers sharing a network address |
| **PRD** | Product requirements document: the need, goals and measures of success, written before the code |
| **Probe** | Periodic check by Kubernetes: readiness decides when a pod receives traffic, liveness when to restart it |
| **RBAC** | Kubernetes permissions: a Role lists allowed actions, a RoleBinding grants them to a service account |
| **Registry** | Server that stores container images, such as GitHub Container Registry or Docker Hub |
| **REST API** | HTTP interface where URLs name resources and methods (`GET`, `POST`, `PUT`, `DELETE`) act on them |
| **Rollout** | Gradual replacement of a Deployment's pods with a new version |
| **ruff** | Fast Python linter |
| **SBOM** | Software bill of materials: the list of every package an image contains, with versions |
| **Secret** | Kubernetes object holding sensitive values such as passwords, given to pods as environment variables |
| **Service** | Stable Kubernetes address that forwards traffic to the matching pods |
| **Service account** | Identity used by pods, here by the Tekton tasks, when they call the Kubernetes API |
| **Smoke test** | Quick end-to-end check that a deployment works: create, read and delete an account |
| **SQLAlchemy** | Python library that maps the `Account` class to a database table |
| **Talisman** | Flask extension that redirects to HTTPS and adds security headers |
| **Tekton** | CI/CD system that runs inside Kubernetes: each pipeline step runs as a pod |
| **Trivy** | Scanner that finds known vulnerabilities in an image and generates its SBOM |
| **uv** | Fast Python package and project manager; installs the exact versions recorded in `uv.lock` |
| **Workspace** | Tekton volume shared by the tasks of a pipeline, here holding the cloned code |

## Credits

Started from the IBM Skills Network DevOps capstone template; see the Git
history for how it evolved. Licensed under the Apache License 2.0, see
[LICENSE](LICENSE).
