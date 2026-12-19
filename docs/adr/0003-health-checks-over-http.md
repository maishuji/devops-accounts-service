# ADR 0003: Keep health checks on plain HTTP

- **Status:** Accepted (retroactive, implemented in pull request #1)
- **Date:** 2026-12-19

## Context

Talisman redirects every HTTP request to HTTPS, because TLS is expected to
end at an ingress in front of the service. Kubernetes probes call the pod
directly over plain HTTP, so `/health` answered with a redirect and the
probes could never succeed.

## Decision

Exempt `/health` from the HTTPS redirect. All other routes keep it.

## Consequences

- Probes work without TLS inside the pod.
- `/health` returns no sensitive data, so plain HTTP is acceptable there.
- A test checks both behaviors: `/health` answers `200`, `/` redirects.

## Alternatives considered

- **Disable the redirect everywhere:** weaker default if the service is ever
  exposed without an ingress.
- **TLS inside the pod:** needs certificates in every pod for no real gain
  behind an ingress.
- **TCP probes:** would not detect an application that accepts connections
  but cannot answer.
