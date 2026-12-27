# 0005: PostgreSQL, pgx and goose

**Status:** accepted, 2026-12-26

## Context

Persistent game data needs transactions and strong consistency. The specification mandates PostgreSQL.

## Decision

- PostgreSQL **18.7** is the only source of truth for persistent data, and only the backend connects to it.
- [pgx](https://github.com/jackc/pgx) **5.13.0** (MIT) provides the driver and connection pool.
- [goose](https://github.com/pressly/goose) **3.30.2** (MIT) runs SQL migrations as a library, embedded in the backend binary.
- Migrations run on demand with `make migrate`, not at startup. An advisory lock serializes concurrent runs.
- The first migration is empty. It establishes tracking without inventing a schema.

## Consequences

- Schema changes are deliberate and separate from starting the application. The backend may therefore run against an outdated schema; this matters once queries exist.
- A newer pgx, 5.14.1, was published on the day of this decision and was avoided until it has seen some use.

## Alternatives

golang-migrate is comparable; goose was preferred because it keeps `Up` and `Down` in one file. An ORM would hide SQL that this project wants to control.
