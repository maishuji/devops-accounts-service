IMAGE ?= accounts:local
REVISION ?= $(shell git rev-parse HEAD 2>/dev/null || echo unknown)
DATABASE_URI ?= postgresql+psycopg://postgres:postgres@localhost:5432/postgres
export DATABASE_URI

.DEFAULT_GOAL := help
.PHONY: help install db dbrm lint test run build secret deploy smoke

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

secret: ## Create the database secret with a random password
	kubectl create secret generic postgresql \
		--from-literal=database-name=accounts \
		--from-literal=database-user=accounts \
		--from-literal=database-password="$$(openssl rand -hex 16)"

deploy: ## Deploy IMAGE and a demo database to the current cluster
	./deploy/deploy.sh $(IMAGE)

smoke: ## Create, read and delete an account on the deployed service
	./deploy/smoke-test.sh
