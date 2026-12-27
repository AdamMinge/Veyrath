# Development

## Setup

Install the [prerequisites](../README.md#prerequisites), then run:

```bash
make setup
```

It checks the tools, creates `.env` with a random database password, downloads Godot 4.8 into `.tools/` if no matching version is installed, imports the Godot project and downloads the Go modules. Running it again changes nothing that already exists.

To use a specific Godot executable, set `GODOT=/path/to/godot`. The version must match exactly.

### Platform notes

- **Linux** (x86_64, arm64): fully supported.
- **Windows:** use WSL2; not tested. A native client for players is planned for the end of the MVP.
- **macOS:** not tested. Install Godot 4.8 yourself, set `GODOT`, and install a current Bash and GNU coreutils; the system Bash 3.2 is too old.

## Running the services

### Docker

```bash
make up        # build and start everything, wait until healthy
make logs      # follow the logs
make down      # stop; the database is kept
```

| Service | Address |
|---|---|
| Game server | `127.0.0.1:7777/udp` |
| Backend | `http://127.0.0.1:8080` |
| PostgreSQL | `127.0.0.1:55432` |

Change the ports in `.env` if they are taken. To delete the database as well, run `docker compose down --volumes`.

`POSTGRES_PASSWORD` only takes effect when the database volume is first created. After changing it, either delete the volume or change the password in PostgreSQL too.

### From source

- **Client:** `make client`. For a run without a window: `tools/run-game.sh client --headless`.
- **Game server:** stop the Docker one first (`docker compose stop game-server`), then `make server`.
- **Backend:** needs a local Go 1.27.5 and the database from `make up`. Stop the Docker backend first (`docker compose stop backend`), then:

  ```bash
  set -a; source .env; set +a
  cd backend && POSTGRES_PORT=$POSTGRES_HOST_PORT go run ./cmd/api
  ```

In the Godot editor, open `game/project.godot`. F5 runs the client. To run the server, open `server/bootstrap/server_main.tscn` and press F6.

## Database migrations

Migrations are SQL files in `backend/migrations/`, named `NNNNN_description.sql`, in [goose](https://github.com/pressly/goose) format:

```sql
-- +goose Up
CREATE TABLE example (id bigint PRIMARY KEY);

-- +goose Down
DROP TABLE example;
```

```bash
make migrate                 # apply all pending migrations
make migrate ACTION=status   # list migrations and the current version
make migrate ACTION=down     # revert the latest one
```

Each migration runs in a transaction. Never change one that has been merged. `00001_baseline.sql` is intentionally empty.

## Testing

| Command | Covers | Needs |
|---|---|---|
| `make test-game` | GECS, simulation, protocol, configuration, module boundaries, and client/server connections over local sockets | Godot |
| `make test-backend` | Configuration, endpoints, shutdown, PostgreSQL and migrations, with the race detector | Docker |
| `make test` | Both of the above | both |
| `make smoke-test` | The real images, a real client, a database outage and graceful shutdown | both |
| `make lint` | Formatting, static analysis, Dockerfiles, workflow, Compose file, unmodified addons | Docker, network |

Run a part of a suite:

```bash
tools/test-game.sh -gunit_test_name=handshake      # tests whose name contains "handshake"
tools/test-backend.sh -run Migrat ./internal/database
```

The smoke test uses its own Compose project, free ports and a temporary volume, so it does not disturb a running environment. Without `POSTGRES_HOST`, a plain `go test` skips the database tests; `make test-backend` always runs them.

GUT 9.7.1 officially supports Godot 4.7. It prints a notice that it may not be compatible with 4.8; its own test suite passes there.

## Debugging

- **More detail:** set the relevant `*_LOG_LEVEL` to `debug`, in `.env` or for one command: `VEYRATH_SERVER_LOG_LEVEL=debug make server`.
- **Breakpoints:** run the client or server scene from the editor.
- **Inspecting the ECS:** GECS adds a *GECS* tab to the editor's debugger. Enable `gecs/settings/debug_mode` in the project settings, or start with `--gecs-debug`. It slows the simulation down, so do not commit it.
- **Database:** `docker compose exec postgres psql -U veyrath veyrath`
- **"Could not find type" or "Identifier not declared"** after pulling changes: the class cache is outdated. Run any `make` command that uses Godot, or `godot --headless --path game --import`.
- **Leak messages when the editor closes** (`ObjectDB instances were leaked`, `resources still in use at exit`) come from the GECS editor plugin and are harmless.

## Configuration

All settings are environment variables. Docker Compose reads `.env`; `make client` and `make server` read their own variables from it, and variables that are already set take precedence. Applications report all invalid values and refuse to start.

### Docker Compose

| Variable | Default | Meaning |
|---|---|---|
| `POSTGRES_HOST_PORT` | `55432` | Published PostgreSQL port |
| `VEYRATH_BACKEND_HOST_PORT` | `8080` | Published backend port |
| `VEYRATH_SERVER_HOST_PORT` | `7777` | Published game-server port (UDP) |

Compose passes these settings on to the containers: `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, `VEYRATH_BACKEND_LOG_LEVEL`, `VEYRATH_SERVER_TICK_RATE`, `VEYRATH_SERVER_LOG_LEVEL` and `VEYRATH_SERVER_BACKEND_CHECK_INTERVAL_SECONDS`. To use others there, add them to `compose.yaml`.

### Game server

| Variable | Default | Meaning |
|---|---|---|
| `VEYRATH_SERVER_BIND_ADDRESS` | `127.0.0.1` | Listening address; `*` for all interfaces |
| `VEYRATH_SERVER_PORT` | `7777` | UDP port |
| `VEYRATH_SERVER_MAX_CLIENTS` | `32` | Simultaneous connections, 1 to 4095 |
| `VEYRATH_SERVER_HANDSHAKE_TIMEOUT_SECONDS` | `5` | Time a peer has to complete the handshake |
| `VEYRATH_SERVER_TICK_RATE` | `30` | Simulation steps per second, 1 to 240 |
| `VEYRATH_SERVER_BACKEND_URL` | `http://127.0.0.1:8080` | Base URL of the backend |
| `VEYRATH_SERVER_BACKEND_CHECK_INTERVAL_SECONDS` | `10` | Time between readiness checks |
| `VEYRATH_SERVER_LOG_LEVEL` | `info` | `debug`, `info`, `warning` or `error` |

### Game client

| Variable | Default | Meaning |
|---|---|---|
| `VEYRATH_CLIENT_SERVER_HOST` | `127.0.0.1` | Game-server host |
| `VEYRATH_CLIENT_SERVER_PORT` | `7777` | Game-server port |
| `VEYRATH_CLIENT_CONNECT_TIMEOUT_SECONDS` | `5` | Time limit for connecting, including the handshake |
| `VEYRATH_CLIENT_LOG_LEVEL` | `info` | As for the game server |

### Backend

| Variable | Default | Meaning |
|---|---|---|
| `VEYRATH_BACKEND_LISTEN_ADDRESS` | `127.0.0.1:8080` | Listening address |
| `VEYRATH_BACKEND_LOG_LEVEL` | `info` | `debug`, `info`, `warn` or `error` |
| `VEYRATH_BACKEND_REQUEST_TIMEOUT` | `5s` | Time limit for one request |
| `VEYRATH_BACKEND_SHUTDOWN_TIMEOUT` | `10s` | Time for running requests to finish |
| `VEYRATH_BACKEND_DB_MAX_CONNECTIONS` | `10` | Size of the connection pool |
| `VEYRATH_BACKEND_DB_CONNECT_TIMEOUT` | `3s` | Time limit for a new database connection |
| `POSTGRES_HOST`, `POSTGRES_PORT` | `127.0.0.1`, `5432` | Database address |
| `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB` | required | Database credentials and name |
| `POSTGRES_SSLMODE` | `prefer` | PostgreSQL TLS mode |

`VEYRATH_SHUTDOWN_FILE` is set by `tools/graceful-godot.sh` and is not meant to be configured.

## Updating dependencies

| Dependency | Pinned in |
|---|---|
| Godot, GECS, GUT, lint images | `tools/versions.env` |
| Go, Alpine, Debian, gdtoolkit | `infrastructure/docker/*.Dockerfile` |
| PostgreSQL | `compose.yaml` |
| Go modules | `backend/go.mod` |
| GitHub Actions | `.github/workflows/ci.yml`, by commit |

After an update, run `make lint test smoke-test` and adjust the version table in the README. For addons, also follow [game/addons/README.md](../game/addons/README.md). A new Go version must be changed in `backend/go.mod` too.
