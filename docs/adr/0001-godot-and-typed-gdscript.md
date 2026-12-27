# 0001: Godot 4 and typed GDScript

**Status:** accepted, 2026-12-26

## Context

The project needs an open-source engine for a 2D client and a dedicated server that can share code. The specification mandates Godot 4 and typed GDScript.

## Decision

- Use Godot **4.8-stable**, pinned by version and checksum in `tools/versions.env`.
- Client and server are two entry scenes of one project and share `game/shared`.
- Static typing is enforced: `untyped_declaration` is an error in the project settings.

Godot 4.8 was chosen over the more mature 4.7.2 after running the addons' own tests on it: GECS passed all 645 core and network tests; GUT's unit tests had no failures (six were skipped, mostly because they need a display).

## Consequences

- One language and one set of protocol and ECS definitions on both sides.
- GDScript is slower than C# or C++. If profiling shows a need, hot code can move to a GDExtension.
- 4.8 is recent and GUT does not list it as supported yet. Falling back to 4.7.2 means changing `tools/versions.env` and `config/features` in `project.godot`.

## Alternatives

C# offers better performance but adds the .NET toolchain, and GECS is written in GDScript. A separate project for the server would duplicate shared code.
