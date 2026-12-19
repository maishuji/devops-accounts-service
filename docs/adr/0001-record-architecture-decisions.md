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
alternatives considered. Product needs are described first in a PRD in
`docs/prd/`.

- A decision starts as **Proposed**.
- It becomes **Accepted** in the pull request that implements it. That pull
  request adds an **Implementation** section describing what was built and
  how it was tested.
- A **retroactive** ADR records a decision already in the code. It is
  accepted directly and needs no Implementation section.
- An accepted ADR is not rewritten. A later ADR can mark it **Superseded**.

## Consequences

- Each pull request is small and tied to one decision.
- Reviewers can discuss a decision before code depends on it.
- New contributors can learn why the project looks the way it does.
- Writing an ADR takes time, so small or easily reversed choices do not get one.

## Alternatives considered

- **Pull request descriptions only:** the reasoning exists, but it is
  scattered and hard to find once the pull request is closed.
- **A wiki:** lives outside the repository, so it is not reviewed or versioned
  with the code it describes.
