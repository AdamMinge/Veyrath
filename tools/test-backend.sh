#!/usr/bin/env bash
# Runs the Go tests against a disposable PostgreSQL container.
#
# Usage: tools/test-backend.sh [go test arguments...]   default: ./...
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# The same PostgreSQL version as the development environment.
image="$(sed -n 's/^ *image: \(postgres:.*\)$/\1/p' "$root/compose.yaml")"
name="veyrath-test-$$"

cleanup() {
    docker rm --force --volumes "$name" >/dev/null 2>&1 || true
    docker network rm "$name" >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker network create "$name" >/dev/null
docker run --detach --name "$name" --network "$name" --tmpfs /var/lib/postgresql \
    --env POSTGRES_USER=test --env POSTGRES_PASSWORD=test --env POSTGRES_DB=test \
    "$image" -c fsync=off >/dev/null

for ((attempt = 0; ; attempt++)); do
    docker exec "$name" pg_isready --quiet --host 127.0.0.1 --username test && break
    ((attempt < 150)) || fail "PostgreSQL did not start"
    sleep 0.2
done

go_docker_args=(
    --network "$name"
    --env "POSTGRES_HOST=$name" --env POSTGRES_USER=test
    --env POSTGRES_PASSWORD=test --env POSTGRES_DB=test
)
in_go_container go test -race -count=1 "${@:-./...}"
