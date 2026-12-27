# 0009: Durable changes are confirmed after a transaction

**Status:** accepted, 2026-12-27. Not implemented yet. Source: E12-04 to E12-04.4, E12-07.3, E12-07.4.

## Context

Items and progress must survive crashes and lost connections, and must never be duplicated. The game server decides what happens in a fight, but several game servers will share one economy.

## Decision

- The running fight stays in the game server's memory. Experience, progression, quests, items, gold and unlocks are durable: the player sees them as final only after the backend has committed them.
- The backend owns durable operations. Changing an owner and settling the payment is one database transaction.
- Every individual item has a permanent unique ID. Shared definitions and the state of one item are stored separately.
- Repeating an operation after a lost connection returns the first result and has no second effect.
- For one-time rewards, the right to collect and the collection itself are recorded separately.
- Definitions and saved data carry versions.
- The game server calls the backend asynchronously, outside the simulation tick.

## Consequences

- Confirmations arrive later than the action. The client needs a visible "pending" state.
- The game server must handle requests that are still open, late answers and an unavailable backend.
- Related changes should share one transaction, so that a large fight does not cause one write per enemy.
- A character's position is not on the list. It may be saved periodically.

## Open

How the operation key is built and how long results are kept (proposal E12-04.5), and what happens to cooldowns, penalties and running effects when a player disconnects (E12-04.6).

## Alternatives

Saving the whole character periodically is simpler, but a crash loses confirmed loot and a trade can duplicate it. Letting game servers write to the database would leave no single place that resolves conflicting changes.
