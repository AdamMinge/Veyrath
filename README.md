# Veyrath

Veyrath is a self-hostable multiplayer 2D MMORPG/ARPG: a persistent shared world in the spirit of Tibia, with the real-time combat and character progression of modern action RPGs, presented in pixel art.

**Status: 0.1.0, technical foundation.** The client, game server, backend and database run and talk to each other. There is no gameplay yet. The first gameplay tasks are planned.

## Technology

| Layer | Technology | Version |
|---|---|---|
| Client and game server | Godot, typed GDScript | 4.8 |
| Simulation | [GECS](https://github.com/csprance/gecs) (entity component system) | 9.3.4 |
| Client to game server | ENet / UDP | built into Godot |
| Backend | Go, standard library HTTP | 1.27.5 |
| Database access and migrations | pgx, goose | 5.13.0, 3.30.2 |
| Database | PostgreSQL | 18.7 |
| Godot tests | [GUT](https://github.com/bitwes/Gut) | 9.7.1 |
| Local infrastructure | Docker Compose | v2 |

## Prerequisites

- Linux (x86_64 or arm64), or Windows through WSL2. See the [platform notes](docs/DEVELOPMENT.md#platform-notes).
- Docker with Compose v2
- Bash 4+, GNU Make, Git, curl, unzip

Godot 4.8 is downloaded into the project if it is not installed. Go is not required: Go commands run in a container.

## Quick start

```bash
make setup     # check tools, create .env, install Godot if needed
make up        # start PostgreSQL, the backend and the game server
make migrate   # create the database schema
make client    # start the game client
```

The client opens an empty window and logs `connected to server`. Close it or press Ctrl+C to quit. `make down` stops the services and keeps the database.

## Commands

| Command | Purpose |
|---|---|
| `make setup` | Prepare a checkout; safe to repeat |
| `make up` / `make down` | Start / stop the services in Docker |
| `make build` | Build the service images |
| `make logs` | Follow the service logs |
| `make migrate` | Apply migrations; `ACTION=down` or `ACTION=status` for others |
| `make client` / `make server` | Run the client / game server from source |
| `make test` | Go and Godot tests (`test-backend` and `test-game` separately) |
| `make smoke-test` | End-to-end test of the complete stack |
| `make lint` / `make format` | Check / reformat the code |

## Scope

Included: application bootstraps, configuration, logging, the protocol handshake, an empty fixed-timestep GECS simulation, backend health endpoints, migration tooling, tests and CI.

Not included: any gameplay, accounts, authentication, or production deployment. **Do not expose the game server to the internet: it accepts anyone.**

## Documentation

- [Architecture](docs/ARCHITECTURE.md): what exists, what is planned, and the boundaries between them
- [Development](docs/DEVELOPMENT.md): running, testing, debugging and configuration
- [Project structure](docs/PROJECT_STRUCTURE.md): what belongs where
- [Architecture decisions](docs/adr/README.md)

## Openness

The technology in this repository is intended to be public, together with a small playable sample package. Design documents, official maps, balance, story, art and music are kept private ([ADR 0010](docs/adr/0010-public-technology-private-content.md)). No license has been chosen yet, so no rights are granted so far.

Third-party addons and their licenses are listed in [game/addons/README.md](game/addons/README.md).
