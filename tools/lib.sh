# shellcheck shell=bash
# Shared helpers, sourced by the scripts in this directory.

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=tools/versions.env
source "$root/tools/versions.env"

fail() {
    echo "error: $*" >&2
    exit 1
}

# Prints the path of a Godot executable of exactly the pinned version. Looks at
# $GODOT, then .tools/godot, then PATH.
find_godot() {
    local candidate
    for candidate in "${GODOT:-}" "$root/.tools/godot" godot godot4; do
        candidate="$(command -v "$candidate")" || continue
        if [[ "$("$candidate" --version 2>/dev/null)" == "$GODOT_VERSION.stable"* ]]; then
            echo "$candidate"
            return
        fi
    done
    fail "Godot $GODOT_VERSION not found. Run 'make setup', or set GODOT=/path/to/godot."
}

# Imports assets and registers global script classes. Godot needs this after a
# fresh checkout and whenever classes were added.
import_game() { # <godot>
    local output
    if ! output="$("$1" --headless --path "$root/game" --import 2>&1)" ||
        grep -q "SCRIPT ERROR\|Parse Error" <<<"$output"; then
        echo "$output" >&2
        fail "the Godot project could not be imported"
    fi
}

# Runs a command in the pinned Go toolchain container, in backend/. Additional
# `docker run` options are taken from the array go_docker_args.
go_docker_args=()
in_go_container() {
    docker build --quiet --target toolchain --tag veyrath/go-toolchain \
        --file "$root/infrastructure/docker/backend.Dockerfile" "$root/backend" >/dev/null
    mkdir -p "$root/.cache/go"
    docker run --rm --user "$(id -u):$(id -g)" \
        --volume "$root/backend:/src" --volume "$root/.cache/go:/cache" \
        --env HOME=/tmp --env GOCACHE=/cache/build --env GOMODCACHE=/cache/mod \
        --env GOFLAGS=-modcacherw \
        "${go_docker_args[@]}" veyrath/go-toolchain "$@"
}
