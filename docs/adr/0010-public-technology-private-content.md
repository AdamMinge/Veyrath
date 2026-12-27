# 0010: Public technology, private official content

**Status:** accepted, 2026-12-27. Source: E12-08 to E12-08.6.

## Context

The technology is meant to be open so that others can run and extend it. The official game should keep its own identity, and its content must not leak through the public code.

## Decision

- This monorepo is intended to be public. It holds the client, game server, backend, game mechanics, editors, generators, schemas and data formats.
- Official maps, balance, definitions, story, dialogues, quests, art, animations and music belong to a **separate private repository**. The name, logo and brand stay under the owner's control.
- The design documents in `specs/` and `plan/` are private too. This repository ignores them, and public files neither link to them nor copy from them.
- A small playable **sample package** will be public, so that anyone can run a server without official data.
- The origin, tools, source material, terms of use and approval of every asset are recorded, whether it was made by hand or with AI.
- Player data, secrets and the production environment are always private.
- Assume that everyone can read the server's code and every file and packet the client receives. Hidden information is protected by not sending it.
- Licenses for code, tools, data and art are chosen separately, before the respective publication.

## Consequences

- Code, tests and the smoke test must work without official content.
- The sample package has to be maintained alongside the official one.
- Nothing may be described as licensed until a license has been chosen.
- Ignored files have no history or backup here. The design documents need their own private storage.

## Alternatives

Everything public would give up control over the official game. Everything private would give up self-hosting and outside contributions.
