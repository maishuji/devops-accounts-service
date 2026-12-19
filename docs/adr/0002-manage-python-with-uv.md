# ADR 0002: Manage Python and dependencies with uv

- **Status:** Accepted (retroactive, implemented in pull request #1)
- **Date:** 2026-12-19

## Context

The project used a `requirements.txt` file and pip. Versions of indirect
dependencies were not recorded, so two installs could differ, and each tool
(local setup, Docker, CI, Tekton) installed Python packages its own way.

## Decision

Declare dependencies in `pyproject.toml` and lock every version, including
indirect ones, in `uv.lock`. Every environment installs with
`uv sync --locked`, which fails if the lock file is out of date.

## Consequences

- Local runs, the image, CI and Tekton get identical package versions.
- Installs are fast enough to run on every CI job without a heavy cache.
- Contributors need uv; it can also install the right Python version.

## Alternatives considered

- **pip with pinned requirements and pip-tools:** works, but needs an extra
  tool to lock indirect dependencies and does not manage Python versions.
- **Poetry:** locks dependencies too, but is slower and its lock format is
  tied to Poetry only.
