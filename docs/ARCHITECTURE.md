# Architecture

This document separates what is **implemented** from what is only **planned**. Reasons for the main choices are in the [architecture decision records](adr/README.md).

## Overview (implemented)

```text
Godot client                          runs on the player's machine
    |
    |  ENet / UDP: versioned handshake
    v
Godot headless game server            authoritative simulation
    |-- bootstrap    composition, settings, shutdown
    |-- networking   clients and handshake
    |-- simulation   GECS world, fixed timestep
    |-- backend      availability of the Go backend
    |
    |  HTTP / JSON: GET /readyz
    v
Go backend                            persistent application services
    |-- transport    HTTP
    |-- database     connection pool, migrations
    |
    |  SQL
    v
PostgreSQL                            source of truth for persistent data
```

Each component talks only to its neighbour. In Docker Compose this is also enforced by the network: the game server is not attached to the database network.

## Responsibilities

| Component | Implemented | Planned |
|---|---|---|
| Client | Startup, connection lifecycle, handshake, clean exit | Input, rendering, animation, audio, UI. It sends intentions and shows results; it never decides them |
| Game server | Startup, handshake, empty simulation, backend monitoring, graceful shutdown | All real-time gameplay decisions |
| Backend | Health, readiness, migrations | Accounts, characters, economy and other persistent services, as modules of one application |
| PostgreSQL | Migration tracking only | All persistent game data |

## Simulation (implemented)

`Simulation` owns one GECS `World`:

1. `start(systems)` creates an empty world and registers the systems. In production the list is empty.
2. On every main-loop iteration, `FixedTimestep` turns the elapsed monotonic time into zero or more whole steps. The default is 30 steps per second.
3. Each step processes the groups in `SystemGroups.ORDER`: `pre_simulation`, `simulation`, `post_simulation`. Inside a group, `System.deps()` determines the order, then registration order. Every step receives the same delta.
4. `stop()` destroys the world with its entities and systems. A stopped simulation can be started again.

**Overload:** after a stall, at most five steps run at once. The remainder is dropped and logged, so the simulation slows down instead of falling ever further behind.

**Independence:** the simulation has no reference to networking, backend or presentation code. The main loop runs at four times the tick rate, so network latency is not tied to ticks. HTTP requests are asynchronous and cannot delay a tick.

**Several worlds:** GECS supports isolated worlds in one process as long as the world being changed is also the active `ECS.world`. `Simulation` ensures this for everything that happens inside a tick. See [ADR 0008](adr/0008-world-isolation.md).

## Networking (implemented)

Client and server use Godot's `SceneMultiplayer` over ENet. The handshake runs in its pre-connection phase, so a peer that has not completed it cannot send RPCs and is never reported as connected.

```text
client                                    server
  |---- ENet connect ------------------------>|
  |---- hello (protocol version) ------------>|  validate size, magic, type, version
  |<--- reply (result, server version) -------|
  |                                           |
  accepted: both sides report "connected"     rejected: the server drops the peer
```

- Message layouts are documented in `game/shared/protocol/handshake.gd`. The leading fields never change, so any two versions can recognize that they are incompatible.
- The server ignores repeated messages, and drops malformed, incompatible and silent peers.
- The client reports exactly one outcome per attempt: connected, or failed with a reason.
- Relaying messages between clients is disabled.

**Limits:** nothing is authenticated or encrypted. The handshake checks compatibility, not identity. The server listens on localhost by default and must not be exposed publicly.

**Boundary:** networking reports connections through signals and knows nothing about the simulation. When messages with gameplay meaning are introduced, the server's bootstrap will connect the two sides, and input will be queued for the next tick.

## Persistence (implemented)

- Only the backend connects to PostgreSQL, through a connection pool.
- The backend starts without a database. `/healthz` then still returns 200, while `/readyz` returns 503 until PostgreSQL is reachable.
- Migrations are embedded in the backend binary and run explicitly (`make migrate`), never automatically at startup. A database lock serializes concurrent runs.
- The game server checks `/readyz` at an interval and logs changes. It keeps running without the backend, because nothing depends on it yet.

## Shutdown (implemented)

The backend handles SIGTERM natively and finishes running requests. Godot has no such hook, so `tools/graceful-godot.sh` translates SIGTERM and Ctrl+C into a file that `ShutdownFileWatcher` polls for. The server then disconnects its clients, stops the simulation and exits with code 0. See [ADR 0003](adr/0003-headless-authoritative-server.md).

## Planned, not implemented

These decisions have been accepted but not built. They guide boundaries today. IDs refer to the project's [private design documents](adr/0010-public-technology-private-content.md).

- **Prediction and replication (E12-02).** The client shows its own movement and actions at once, the server decides, and each client receives only what its player may know. See [ADR 0011](adr/0011-client-prediction.md).
- **Durable operations (E12-04).** Items and progress are confirmed only after a backend transaction. Items have permanent IDs, and repeated requests have no second effect. See [ADR 0009](adr/0009-durable-operations.md).
- **Regions and instances (E12-03).** Regions of the shared world can run in separate processes, and private instances start independently. Each maps to one `Simulation`; small instances can share a process. The economy stays common to all of them. The number of worlds per process and the handover between processes are undecided.
- **Data-driven content (E12-05).** Data files describe items, skills, enemies and quests; code provides the rules and behaviour modules. Definitions are validated on import for references, tags, conflicts and cycles, and are kept separate from the state of a single item. Official content stays private. See [ADR 0010](adr/0010-public-technology-private-content.md).
- **Diagnostics (E12-05.4).** It must be possible to reconstruct a fight and to explain what a support gem did.
- **Platforms (E12-06).** Development and testing happen on Linux. Windows remains the main target for players, and its client is tested at the end of the MVP, so client code must not depend on the operating system. Servers run on Linux. Computers with integrated graphics are a target.
- **Accounts.** Accounts in the backend, credentials verified before a client is admitted, and an encrypted transport (Godot supports DTLS for ENet).
- **Backend API.** Application endpoints under a version prefix such as `/v1/`, and authentication between the game server and the backend.

Additional databases, message brokers, microservices and cloud orchestration are ruled out for now (E12-07.6).
