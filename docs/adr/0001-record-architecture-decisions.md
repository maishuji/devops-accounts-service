# ADR 0001: Record architecture decisions

- **Status:** Accepted
- **Date:** 2026-12-19

## Context

Choices such as the registry, the deployment tool or how secrets are handled
shape the project for a long time. Without a record, the reasons are lost and
the same discussions come back.

## Decision

Each significant decision gets a short Markdown file in `docs/adr/`, numbered
in order, with its context, the decision, its consequences and the
alternatives considered. A decision starts as **Proposed**. It becomes
**Accepted** in the pull request that implements it, which adds an
**Implementation** section describing what was built and how it was tested.
After that it is not edited, except to mark it **Superseded** by a later ADR. Product needs are described first in a
PRD in `docs/prd/`.

## Consequences

- Each pull request is small and tied to one decision.
- Reviewers can discuss a decision before code depends on it.
- New contributors can learn why the project looks the way it does.
- Writing an ADR takes time, so small or easily reversed choices do not get one.
