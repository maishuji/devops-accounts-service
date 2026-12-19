FROM python:3.14-slim

LABEL org.opencontainers.image.title="accounts-service" \
      org.opencontainers.image.description="Accounts REST API" \
      org.opencontainers.image.source="https://github.com/maishuji/devops-accounts-service" \
      org.opencontainers.image.licenses="Apache-2.0"

COPY --from=ghcr.io/astral-sh/uv:0.14 /uv /usr/local/bin/uv

WORKDIR /app
ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_DOWNLOADS=never \
    PATH="/app/.venv/bin:$PATH"

# Dependencies first, so code changes reuse this layer
COPY pyproject.toml uv.lock ./
RUN uv sync --locked --no-dev --no-cache

COPY service/ ./service/

# Numeric user, so Kubernetes can verify runAsNonRoot
RUN useradd --uid 1000 app
USER 1000

EXPOSE 8080
CMD ["gunicorn", "--bind=0.0.0.0:8080", "--log-level=info", "service:app"]
