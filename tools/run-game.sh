#!/usr/bin/env bash
# Runs the game client or the dedicated server from source.
#
# Usage: tools/run-game.sh client|server [godot arguments...]
#
# Settings come from the environment, then from .env.
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

app="${1:-}"
shift || true
case "$app" in
    client) arguments=(--path "$root/game") ;;
    server) arguments=(--headless --path "$root/game" res://server/bootstrap/server_main.tscn) ;;
    *) fail "usage: run-game.sh client|server [godot arguments...]" ;;
esac

# Only this application's own variables are passed on, never the credentials
# that .env also contains.
prefix="VEYRATH_${app^^}_"
if [[ -f "$root/.env" ]]; then
    while IFS='=' read -r name value; do
        if [[ "$name" == "$prefix"* && -z "${!name:-}" ]]; then
            export "$name=$value"
        fi
    done <"$root/.env"
fi

godot="$(find_godot)"
import_game "$godot"
exec "$root/tools/graceful-godot.sh" "$godot" "${arguments[@]}" "$@"
