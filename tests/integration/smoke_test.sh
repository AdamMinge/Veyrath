#!/usr/bin/env bash
# End-to-end test of the complete stack: builds and starts the Docker Compose
# services in an isolated project with free ports and an empty volume, connects
# a real Godot client, exercises failure handling and checks a clean shutdown.
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/../../tools/lib.sh"

work_dir="$(mktemp -d)"
project="veyrath-smoke-$$"

# Port 0 publishes on a free port, so a running development stack is unaffected.
cat >"$work_dir/env" <<EOF
POSTGRES_USER=smoke
POSTGRES_PASSWORD=smoke-$RANDOM$RANDOM
POSTGRES_DB=smoke
POSTGRES_HOST_PORT=0
VEYRATH_BACKEND_HOST_PORT=0
VEYRATH_SERVER_HOST_PORT=0
VEYRATH_SERVER_BACKEND_CHECK_INTERVAL_SECONDS=1
EOF

compose() {
    docker compose --project-directory "$root" --env-file "$work_dir/env" \
        --project-name "$project" --progress quiet "$@"
}

cleanup() {
    local status=$?
    if ((status != 0)); then
        echo "--- service logs ---" >&2
        compose logs --no-color --tail 40 >&2 || true
    fi
    compose down --volumes --timeout 5 >/dev/null 2>&1 || true
    rm -rf "$work_dir"
    exit "$status"
}
trap cleanup EXIT

pass() { echo "ok - $*"; }

eventually() { # <description> <command...>
    local description="$1" deadline=$((SECONDS + 15))
    shift
    until "$@"; do
        ((SECONDS < deadline)) || fail "timed out: $description"
        sleep 0.2
    done
    pass "$description"
}

logs_contain() { # <service> <text>
    # Not a pipe: grep -q would close it early and fail under pipefail.
    grep -qF "$2" <<<"$(compose logs --no-color "$1" 2>&1)"
}

http_status() { # <path>
    curl --silent --output /dev/null --max-time 6 --write-out '%{http_code}' "$backend_url$1" || true
}

has_status() { # <path> <expected>
    [[ "$(http_status "$1")" == "$2" ]]
}

exit_code() { # <service>
    docker inspect --format '{{.State.ExitCode}}' "$(compose ps --all --quiet "$1")"
}

godot="$(find_godot)"
import_game "$godot" &
import_job=$!
compose build
wait "$import_job"

compose up --detach --wait --wait-timeout 120
pass "all services start and become healthy"
backend_url="http://$(compose port backend 8080)"
server_port="$(compose port --protocol udp game-server 7777 | sed 's/.*://')"

has_status /healthz 200 || fail "/healthz is not 200"
has_status /readyz 200 || fail "/readyz is not 200"
pass "backend is live and ready"

compose run --rm backend migrate up >/dev/null
version="$(compose exec --no-TTY postgres \
    psql --username smoke --dbname smoke --tuples-only --no-align \
    --command 'SELECT max(version_id) FROM goose_db_version')"
[[ "$version" -ge 1 ]] || fail "migrations were not recorded"
pass "migrations are applied (version $version)"

eventually "game server reaches the backend" logs_contain game-server "backend is ready"
if compose exec --no-TTY game-server getent hosts postgres >/dev/null; then
    fail "the game server can resolve the database host"
fi
pass "game server cannot reach the database directly"

VEYRATH_CLIENT_SERVER_HOST=127.0.0.1 VEYRATH_CLIENT_SERVER_PORT="$server_port" \
    "$root/tools/graceful-godot.sh" "$godot" --headless --path "$root/game" \
    >"$work_dir/client" 2>&1 &
client_job=$!
eventually "client completes the handshake" grep -q "connected to server" "$work_dir/client"
eventually "server reports the client" logs_contain game-server "client connected"
kill -TERM "$client_job"
wait "$client_job" || fail "the client did not exit cleanly: $(cat "$work_dir/client")"
eventually "server notices the client leaving" logs_contain game-server "client disconnected"

probe_status=0
"$godot" --headless --path "$root/game" -s res://tests/fixtures/handshake_probe.gd \
    -- 127.0.0.1 "$server_port" 999 >"$work_dir/probe" 2>&1 || probe_status=$?
if [[ "$probe_status" != 2 ]] || ! grep -q "incompatible protocol version" "$work_dir/probe"; then
    fail "version 999 was not rejected: $(cat "$work_dir/probe")"
fi
pass "incompatible protocol version is rejected"

compose stop postgres
eventually "backend reports a database outage" has_status /readyz 503
has_status /healthz 200 || fail "/healthz must not depend on the database"
eventually "game server notices the outage" logs_contain game-server "backend is not ready"
compose start postgres
eventually "backend recovers" has_status /readyz 200

compose stop
for service in backend game-server; do
    [[ "$(exit_code "$service")" == 0 ]] || fail "$service exited with $(exit_code "$service")"
done
logs_contain game-server "server stopped" || fail "the game server was killed"
logs_contain backend "backend stopped" || fail "the backend was killed"
pass "services shut down gracefully"
echo "Smoke test passed in ${SECONDS}s"
