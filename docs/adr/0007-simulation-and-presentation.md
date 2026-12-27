# 0007: Simulation separate from presentation, own fixed timestep

**Status:** accepted, 2026-12-26

## Context

Gameplay must be deterministic in its step size, testable without rendering, and independent of frame rate and network traffic.

## Decision

- The simulation is GECS only. Presentation will consist of ordinary Godot nodes on the client that display state and never own it.
- `FixedTimestep`, a small class without engine dependencies, converts elapsed time into whole steps. It calculates with integers, so 30 Hz does not drift.
- `Simulation` feeds it from the monotonic clock and processes the GECS world once per step.
- At most five steps run at once after a stall; the rest is dropped and logged.

## Consequences

- Ticks can be tested without waiting for real time, by calling `step()`.
- Several simulations with different tick rates could run in one process.
- When the server is overloaded, game time runs slower than real time, visibly in the logs.
- Godot's physics engine is not tied to simulation ticks. If it is ever needed on the server, this decision must be revisited.

## Alternatives

Godot's `_physics_process` is also a fixed timestep, but its rate is global to the engine, it is tied to the physics servers and it is difficult to step manually in tests.
