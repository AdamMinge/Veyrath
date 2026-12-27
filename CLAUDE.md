# Veyrath: instructions for AI-assisted development

Veyrath is a server-authoritative 2D MMORPG/ARPG: Godot 4.8 client, headless Godot game server running a GECS simulation, Go backend, PostgreSQL. Read [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) before changing structure and [docs/PROJECT_STRUCTURE.md](docs/PROJECT_STRUCTURE.md) before adding files.

## Requirements and workflow

- `specs/` and `plan/` are private and ignored by Git, so they may be missing from a checkout. If they are, say so instead of guessing requirements. Never commit them, and never link to them or copy from them in public files: technical decisions belong in `docs/`, with at most the decision ID as a source.
- Work with the project owner in Polish. `specs/` and `plan/` are in Polish; code, code comments, commit messages and `docs/` are in English.
- `specs/` holds the owner's decisions. Never edit it. `specs/Claude-Start.md` defines the commands SCAL, PLAN, KROK, SPRAWDŹ, WZNÓW and ZMIANA: read it before executing one.
- Start by reading `plan/03-Stan.md`. `plan/02-Kroki.md` contains the tasks, `plan/01-Zakres.md` the milestone of every requirement, `plan/00-Scalenie.md` the open conflicts and gaps.
- `KROK` means one task: a failing test first, a small change, real checks, an updated `plan/03-Stan.md`, then stop. Do not begin the next task.
- Only decisions marked PRZYJĘTE (accepted) are requirements, along with those in the baseline register that are "Przyjęta" or "Zmieniona". PROPONOWANE and tuning numbers are configurable hypotheses. OTWARTE, ODŁOŻONE, WYCOFANE and KONFLIKT are no basis for implementation: ask. Choose reversible technical details yourself and record them as assumptions in the plan.
- If sources disagree, a full entry beats a summary, and only an explicit ZASTĘPUJE replaces a decision, within its stated scope. File dates and stage numbers decide nothing.
- Cite decision IDs (`D081`, `E12-04`) in plans, ADRs and tests of game rules. Never renumber decisions or tasks.

## Scope

- Implement only what the current task asks for. A gameplay feature needs a task in `plan/02-Kroki.md` that names its decisions. If none exists, say so and stop.
- No speculative code: no placeholder managers, unused interfaces, empty systems, or tables "for later".
- No unrelated refactoring. Prefer the simplest implementation that satisfies the requirement.
- Never replace a mandatory technology (Godot, GDScript, GECS, ENet, Go, PostgreSQL, Docker Compose). If one blocks you, document the blocker and propose the smallest compatible solution.

## Commands

`make lint`, `make test` and `make smoke-test` must pass before work is complete. `make format` fixes formatting. Single suites and tests: see [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md#testing).

Never claim that a check passed without having run it. Report failures and skipped checks.

## Architectural boundaries

- The server is authoritative. Never trust state sent by a client: validate type, size and range, then decide on the server.
- The client talks only to the game server. The game server reaches persistent data only through the Go backend. Only the backend talks to PostgreSQL.
- `game/shared` depends on neither `client` nor `server`. `client` and `server` never depend on each other. Within `server`, only `bootstrap` connects `simulation`, `networking` and `backend`. A test enforces all of this.
- Simulation code never touches networking, persistence, rendering, audio or input, and never blocks or awaits inside a tick.
- The client sends intentions, never results. Hidden information, such as unidentified item properties, undiscovered secrets or other players' private data, is never sent to a client ([ADR 0011](docs/adr/0011-client-prediction.md)).
- Items, gold and progress count as final only after the backend has committed them. Items have permanent IDs, and repeating a request must not repeat its effect ([ADR 0009](docs/adr/0009-durable-operations.md)).
- Any incompatible change to client/server messages increments `Handshake.PROTOCOL_VERSION`. The leading handshake fields are frozen.

## GECS

- GECS is the only ECS. Use its entities, components, systems, queries and command buffers directly; do not wrap or reimplement them. Read `game/addons/gecs/docs/` instead of guessing the API.
- Components hold data only. Behaviour belongs in systems.
- Every system sets `group` to a name from `SystemGroups` and declares ordering inside a group with `deps()`.
- Inside `process()`, make structural changes through `cmd`, and use `q` instead of `ECS.world.query`.
- Only `Simulation` assigns `ECS.world`. Outside a tick, change entities only in the active world ([ADR 0008](docs/adr/0008-world-isolation.md)).
- Do not use GECS's `network` module without a specification and an ADR.
- Never edit `game/addons/`.

## Conventions

- **GDScript:** static types everywhere (untyped declarations are errors), tabs, `gdformat` style. Files are `snake_case`, classes `PascalCase`. GECS files: `c_*.gd` with class `C_Name`, `s_*.gd` with `NameSystem`, `e_*.gd` with `Name`. Pass dependencies through `_init`; avoid autoloads and static mutable state.
- **Go:** standard library first, `gofmt`, `context` for anything that blocks, errors wrapped with `%w`, configuration only in `internal/config`.
- **SQL:** numbered goose migrations with `Up` and `Down`. Never change a migration that has been merged; add a new one.
- **Comments** explain why, not what.

## Tests

- New behaviour needs a test that fails without it. Fix bugs by reproducing them in a test first.
- Synthetic entities, components and systems live only in `game/tests/fixtures/`. Preload them; do not give them a `class_name`.
- Go tests that need a database use `internal/testdb`.

## Public repository

This repository is meant to become public ([ADR 0010](docs/adr/0010-public-technology-private-content.md)). Never add design documents, official maps, balance, story, art or music. Tests and examples use invented sample content. Never publish or push anything without the owner's explicit request.

## Dependencies and secrets

- Prefer free tools that run locally. Do not introduce paid services, hosting or licenses without the owner's decision.
- Add a dependency only when the standard library, Godot or GECS cannot reasonably do the job. Justify it in an ADR or the change description, check its license, and pin the exact version (`tools/versions.env`, Dockerfiles, `compose.yaml`, `go.mod`).
- Never commit credentials. Secrets belong in `.env`, which is ignored by Git.

## Documentation

Update the documentation in the same change: `docs/DEVELOPMENT.md` for settings and commands, `docs/ARCHITECTURE.md` for structure (keep "implemented" and "planned" separate), and a new ADR in `docs/adr/` for significant decisions.
