#!/usr/bin/env bash
# Prepares a checkout for development. Safe to run repeatedly.
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

for tool in docker git curl unzip sha512sum; do
    command -v "$tool" >/dev/null || fail "required tool not found: $tool"
done
docker compose version >/dev/null || fail "Docker Compose v2 is required"
docker info >/dev/null 2>&1 || fail "the Docker daemon is not reachable"

if [[ ! -f "$root/.env" ]]; then
    password="$(od -An -N24 -tx1 /dev/urandom | tr -d ' \n')"
    (
        umask 077
        sed "s/^POSTGRES_PASSWORD=$/POSTGRES_PASSWORD=$password/" "$root/.env.example" >"$root/.env"
    )
    echo "Created .env with a random database password"
fi

if ! godot="$(find_godot 2>/dev/null)"; then
    "$root/tools/install-godot.sh" "$root/.tools"
    godot="$(find_godot)"
fi
echo "Using $godot"
import_game "$godot"

in_go_container go mod download
echo "Setup complete. Next: make up"
