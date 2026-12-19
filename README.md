# Accounts service: from commit to Kubernetes

[![CI](https://github.com/maishuji/devops-accounts-service/actions/workflows/ci.yaml/badge.svg)](https://github.com/maishuji/devops-accounts-service/actions/workflows/ci.yaml)

A small REST API for customer accounts, used to build a complete delivery
chain: tests and linting, a container image, Kubernetes manifests, a CI that
deploys to a temporary cluster on every pull request, and a Tekton pipeline
that takes a branch from clone to rollout.

**Stack:** Python 3.14, uv, Flask, SQLAlchemy, PostgreSQL, Docker, GitHub Actions,
Kubernetes, Tekton, Buildah.

## Delivery chain

```mermaid
flowchart LR
  subgraph CI [GitHub Actions]
    A[lint and test] --> B[build image] --> C[deploy to kind] --> D[smoke test]
  end
  subgraph CD [Tekton]
    E[clone] --> F[lint] & G[test] --> H[build and push] --> I[deploy and wait for rollout]
  end
```

Both paths, and a local deployment, use the same `deploy/deploy.sh`.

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
make secret deploy smoke
```

With Tekton installed in the cluster and the database secret created
(`make secret`), set the image registry in `tekton/run.yaml`, then:

```bash
kubectl apply -f tekton/rbac.yaml -f tekton/tasks.yaml -f tekton/pipeline.yaml
kubectl create -f tekton/run.yaml
```

## Design choices

- **Health checks stay on HTTP.** The API redirects HTTP to HTTPS, but
  Kubernetes probes call the pod directly without TLS, so `/health` is exempt.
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

## Credits

Started from the IBM Skills Network DevOps capstone template; see the Git
history for how it evolved. Licensed under the Apache License 2.0, see
[LICENSE](LICENSE).
