IMAGE ?= accounts:local
OVERLAY ?= dev
NAMESPACE ?= $(shell sed -n 's/^namespace: *//p' deploy/overlays/$(OVERLAY)/kustomization.yaml)
KUBECONFORM ?= docker run --rm -i ghcr.io/yannh/kubeconform:v0.8.0
REVISION ?= $(shell git rev-parse HEAD 2>/dev/null || echo unknown)
DATABASE_URI ?= postgresql+psycopg://postgres:postgres@localhost:5432/postgres
export DATABASE_URI

.DEFAULT_GOAL := help
.PHONY: help install db dbrm lint test run build manifests secret deploy smoke

help: ## Show this help
	@grep -hE '^[a-z]+:.*##' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  %-9s %s\n", $$1, $$2}'

install: ## Install the dependencies with uv
	uv sync --locked

db: ## Start a local PostgreSQL container
	docker run -d --rm --name accounts-db -p 127.0.0.1:5432:5432 -e POSTGRES_PASSWORD=postgres postgres:19-alpine

dbrm: ## Stop the local PostgreSQL container
	docker stop accounts-db

lint: ## Run the linter
	uv run ruff check .

test: ## Run the tests with coverage
	uv run pytest

run: ## Run the service on http://localhost:8080
	uv run gunicorn --bind=127.0.0.1:8080 --log-level=info service:app

build: ## Build the container image
	docker build --label org.opencontainers.image.revision=$(REVISION) -t $(IMAGE) .

manifests: ## Render every overlay and validate it against the Kubernetes schemas
	@for overlay in deploy/overlays/*/; do \
		echo "$$overlay"; \
		kubectl kustomize "$$overlay" | $(KUBECONFORM) -strict -summary - || exit 1; \
	done

secret: ## Create the overlay's namespace and its database secret
	@test -n "$(NAMESPACE)" || { echo "unknown overlay '$(OVERLAY)' and no NAMESPACE given" >&2; exit 1; }
	kubectl create namespace $(NAMESPACE) --dry-run=client -o yaml | kubectl apply -f -
	kubectl -n $(NAMESPACE) create secret generic postgresql \
		--from-literal=database-name=accounts \
		--from-literal=database-user=accounts \
		--from-literal=database-password="$$(openssl rand -hex 16)"

deploy: ## Deploy OVERLAY (default dev) with IMAGE to the current cluster
	./deploy/deploy.sh $(OVERLAY) $(IMAGE)

smoke: ## Create, read and delete an account in the OVERLAY namespace
	NAMESPACE=$(NAMESPACE) ./deploy/smoke-test.sh
