# Project structure

The repository is a modular monorepo. Directories marked *(empty)* define a boundary for later phases and contain no code yet.

## Top level

| Path | Purpose |
|---|---|
| `game/` | The Godot project: client, game server and shared code |
| `backend/` | The Go backend |
| `content/`, `schemas/` | Public sample content as data, and the schemas for all content *(empty)*. Official content belongs to a separate private repository |
| `infrastructure/docker/` | Dockerfiles and container scripts |
| `tools/` | Scripts behind the `make` commands; `versions.env` pins tool versions |
| `tests/integration/` | End-to-end tests that span several services |
| `docs/` | Technical documentation and architecture decisions, in English |
| `.github/workflows/` | Continuous integration |
| `.claude/rules/` | Path-specific instructions that extend `CLAUDE.md` |
| `compose.yaml`, `.env.example` | Local development environment |

The project owner's checkout also contains `specs/` (game design decisions) and `plan/` (scope and tasks). Both are private and ignored by Git. IDs such as D014, E12-04 or K001 in this documentation refer to them.

## `game/`

One Godot project with two entry points: `client/bootstrap/client_main.tscn` (the main scene) and `server/bootstrap/server_main.tscn`.

| Path | Owns | May depend on |
|---|---|---|
| `client/bootstrap/` | Client startup, settings and composition | client modules, `shared` |
| `client/networking/` | Connecting and the client side of the handshake | `shared` |
| `client/presentation/` | Rendering, animation, audio and UI *(empty)* | `shared` |
| `server/bootstrap/` | Server startup, settings and composition | server modules, `shared` |
| `server/simulation/` | GECS world lifecycle and the fixed timestep | `shared` |
| `server/networking/` | Accepting clients and the server side of the handshake | `shared` |
| `server/backend/` | Access to the Go backend | `shared` |
| `shared/ecs/` | ECS definitions used by client and server. `systems/system_groups.gd` defines the execution order; `entities/`, `components/` and `worlds/` are *(empty)* | GECS |
| `shared/protocol/` | Client/server messages and the protocol version | none |
| `shared/configuration/` | Typed access to environment variables | `shared/logging` |
| `shared/logging/` | Diagnostic logging | none |
| `shared/process/` | Shutdown requests from the operating system | none |
| `assets/` | Game assets *(empty)* | none |
| `addons/` | [Third-party code](../game/addons/README.md); never edited | none |
| `tests/` | Godot tests: `unit/`, `integration/` and synthetic `fixtures/` | everything |

`tests/unit/test_project_structure.gd` enforces the dependencies between client, server and shared code, and between the server modules.

## `backend/`

| Path | Owns |
|---|---|
| `cmd/api/` | Entry point and command line |
| `internal/app/` | Composition, startup and shutdown |
| `internal/config/` | Settings from environment variables |
| `internal/transport/` | HTTP routing, middleware and responses |
| `internal/database/` | Connection pool and migration runner |
| `internal/testdb/` | A fresh database for each test that needs one |
| `migrations/` | SQL migrations, embedded into the binary |
