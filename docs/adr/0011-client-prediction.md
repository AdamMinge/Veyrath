# 0011: The client predicts, the server decides

**Status:** accepted, 2026-12-27. Not implemented yet. Source: E12-02.

## Context

Combat with a dash and telegraphed attacks needs an immediate reaction to input. The server is authoritative ([ADR 0003](0003-headless-authoritative-server.md)), and its answer always arrives late.

## Decision

- The client sends intentions, such as a direction, never results, such as a position.
- The client immediately shows its own movement and the start of its actions, including animations and projectiles in flight.
- The server decides movement, costs, hits, damage, status effects and triggers. The client corrects itself when they disagree.
- The rule for movement exists once, in `game/shared/`, and is used by both sides.
- The server sends each client only what that player may know.

## Consequences

- A rejected action must be taken back in a way the player understands.
- Mechanics with short time windows have to be tested with artificial latency.
- Shared rules must not depend on GECS world state that only the server has.

## Open

How commands and results are matched (proposal E12-02.1), and the tick rate: at 30 Hz, the specified 150, 250 and 350 ms are not whole ticks. Task K008 compares 30 and 40 Hz.

## Alternatives

Waiting for the server is simpler but delays every key press by the full round trip. Trusting the client would allow cheating.
