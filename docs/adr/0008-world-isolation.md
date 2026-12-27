# 0008: Isolation of simulation worlds

**Status:** accepted, 2026-12-26

## Context

Zones and private instances will need independent simulation worlds. GECS stores entities, systems, queries and archetypes in each `World`, but also has a global "active" world, `ECS.world`. Its isolation had to be verified.

## Findings for GECS 9.3.4

Entities, components, queries and system execution are isolated between worlds in one process. Some operations, however, use the active world instead of the entity's own:

| Operation | Effect when another world is active |
|---|---|
| Setting `Entity.enabled` | Queries filtered by `enabled()` return outdated results |
| `System.setup()` | Is delayed until the system's world becomes active |
| `Entity.add_components()`, `remove_components()` | The result is correct, but the batch optimization is lost |
| `Entity.get_effective_serialize_config()` | Uses the active world's default |

`ECS.entity_preprocessors`, `ECS.entity_postprocessors` and debug mode apply to all worlds.

`game/tests/unit/test_gecs_world_isolation.gd` and `test_simulation.gd` verify the isolation and the first two limitations.

## Decision

- Several isolated worlds per process are supported under one rule: **the world being changed must be the active world.** `Simulation` activates its world before each tick and before starting and stopping it, so systems need no special care.
- Code outside a tick must not change entities of another world. Input should be queued and applied by systems.
- The server currently runs one world. Every world belongs to one `Simulation`, which has no static state, so the choice between sharing a process and using separate processes stays open.
- GECS is not modified.

## Consequences

- Small instances can share a process.
- All worlds in a process share one thread and one fate: a slow or crashing world affects the others. Busy zones will probably need their own processes.
- The limitations are pinned by tests. If an upgrade of GECS changes them, those tests fail and this record must be reviewed.

## Alternatives

One process per world gives the strongest isolation, but costs roughly 90 MB of memory each. It remains available. Patching GECS would remove the rule but create a fork to maintain.
