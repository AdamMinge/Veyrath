# 0006: ENet with a versioned handshake

**Status:** accepted, 2026-12-26

## Context

Real-time play needs low latency and both reliable and unreliable messages. Incompatible client and server builds must recognize each other instead of misbehaving.

## Decision

- Use Godot's `ENetMultiplayerPeer` with `SceneMultiplayer`.
- Run the handshake in `SceneMultiplayer`'s authentication phase. It has a built-in timeout and keeps peers from sending RPCs until both sides agree.
- Messages are small and binary with a fixed layout. No engine objects are deserialized from the network.
- A single integer, `Handshake.PROTOCOL_VERSION`, must match exactly. The leading fields of both messages are frozen.

## Consequences

- No extra networking dependency, and later features can use RPCs or raw packets.
- Every protocol change requires updating client and server together. That is acceptable before a public release.
- The phase is called "authentication" in Godot, but no identity is verified. There is no encryption.
- A client that is refused because the server is full only sees a timeout.

## Alternatives

A handshake over RPCs would admit peers before checking them and requires matching node paths on both sides. GECS's network module covers replication, which is out of scope and not yet decided.
