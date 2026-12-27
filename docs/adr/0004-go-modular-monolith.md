# 0004: Go backend as a modular monolith

**Status:** accepted, 2026-12-26

## Context

Accounts, characters and the economy need transactional, persistent services, separate from the real-time simulation. The project must stay easy to self-host.

## Decision

- One Go application with explicit internal packages, built on the standard library: `net/http` for routing, `log/slog` for structured logs, `testing` for tests.
- One binary serves the API and runs migrations.
- Configuration comes only from environment variables and is validated completely at startup.
- Go tooling runs in the pinned container image, so contributors do not need Go installed.

## Consequences

- One process to deploy and debug, and transactions can span modules.
- Boundaries between modules rely on package structure and review, not on a network.
- The only direct dependencies are pgx and goose ([ADR 0005](0005-postgresql.md)).

## Alternatives

Microservices would add network failures and operational cost without a current need. A web framework would add little over the standard library's router.
