---
paths:
  - "backend/**"
---

# Go backend

- Run Go through `tools/go.sh`, for example `tools/go.sh mod tidy`, so that the pinned toolchain is used.
- `cmd/api` parses arguments, `internal/app` wires everything together, `internal/transport` speaks HTTP, `internal/database` speaks SQL. Domain packages, once specified, must not import `transport`.
- Future application endpoints live under a version prefix (`/v1/...`). `/healthz` and `/readyz` stay unversioned.
- Do not return internal error details in responses; log them.
- `/healthz` must never depend on the database.
