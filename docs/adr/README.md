# Architecture decision records

Records cover technical decisions. Decisions about the game itself are in private design documents ([ADR 0010](0010-public-technology-private-content.md)). IDs such as D014, E12-04 or K001 refer to them.

Each record states one significant decision, its context and its consequences. Records are not rewritten when a decision changes: add a new one and mark the old one as superseded.

| ADR | Decision |
|---|---|
| [0001](0001-godot-and-typed-gdscript.md) | Godot 4 and typed GDScript |
| [0002](0002-gecs.md) | GECS as the only ECS |
| [0003](0003-headless-authoritative-server.md) | Authoritative server on headless Godot |
| [0004](0004-go-modular-monolith.md) | Go backend as a modular monolith |
| [0005](0005-postgresql.md) | PostgreSQL, pgx and goose |
| [0006](0006-enet-and-handshake.md) | ENet with a versioned handshake |
| [0007](0007-simulation-and-presentation.md) | Simulation separate from presentation, own fixed timestep |
| [0008](0008-world-isolation.md) | Isolation of simulation worlds |
| [0009](0009-durable-operations.md) | Durable changes are confirmed after a transaction |
| [0010](0010-public-technology-private-content.md) | Public technology, private official content |
| [0011](0011-client-prediction.md) | The client predicts, the server decides |

## Deferred decisions

| Topic | To be decided with |
|---|---|
| Licenses | The project owner, before the first publication ([ADR 0010](0010-public-technology-private-content.md)) |
| Message format of the replication; GECS's network module is not planned | Task K001 |
| Rendering method and pixel-art settings | Task K001, as an assumption to confirm on real hardware |
| Exported client for players | Task K005, at the end of the MVP |
| Tick rate | Task K008, by measurement ([ADR 0011](0011-client-prediction.md)) |
| Character state after a disconnect | Task K009 |
| Content file formats | Task K011 |
| Authentication and transport encryption | A separate task, before anyone plays over a network |
| Number of worlds per process, and handing characters over between processes | The plan for M5 ([ADR 0008](0008-world-isolation.md)) |
| Exported server builds | A separate task ([ADR 0003](0003-headless-authoritative-server.md)) |

