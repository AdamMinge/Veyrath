# 0003: Authoritative server on headless Godot

**Status:** accepted, 2026-12-26

## Context

Clients can be modified by their users, so they cannot be trusted with game state. The server needs the same ECS and shared code as the client.

## Decision

- The dedicated server is Godot with `--headless`, started with its own scene. The server image contains no client code, which proves that the server does not depend on it.
- The server validates everything it receives and makes all gameplay decisions.
- The image runs the project from source with the official Godot binary.
- `tools/graceful-godot.sh` provides graceful shutdown. Godot 4.8 terminates on SIGTERM without running any script, and scripts cannot handle signals. The wrapper traps SIGTERM and SIGINT and creates a file; the application polls for it five times per second.

## Consequences

- Client and server share code without a second implementation.
- The container carries the full editor binary. An export with a dedicated-server template would be smaller and start faster, but needs the large export templates. This is deferred until deployment is specified.
- Shutdown starts up to 0.2 seconds after the signal.
- The container health check only verifies that the UDP port is bound, which happens after the simulation has started. It does not detect a hung main loop.

## Alternatives

A server written in Go would perform better but would have to reimplement the simulation. For signals, a native extension would avoid polling but adds a compiled dependency per platform.
