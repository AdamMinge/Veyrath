#!/usr/bin/env bash
# Runs the headless Godot tests. The unit and integration suites are
# independent and run at the same time.
#
# Usage: tools/test-game.sh [GUT options...]   e.g. -gunit_test_name=handshake
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

godot="$(find_godot)"
import_game "$godot"
logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT

run_suite() { # <name> [GUT options...]
    local name="$1"
    shift
    timeout 120 "$godot" --headless --path "$root/game" -s res://addons/gut/gut_cmdln.gd \
        -gconfig=res://.gutconfig.json "-gdir=res://tests/$name/" -gdisable_colors "$@" \
        >"$logs/$name" 2>&1
}

suites=(unit integration)
declare -A jobs
for suite in "${suites[@]}"; do
    run_suite "$suite" "$@" &
    jobs[$suite]=$!
done

status=0
suites_with_tests=0
for suite in "${suites[@]}"; do
    wait "${jobs[$suite]}" || status=1
    cat "$logs/$suite"
    # GUT skips scripts it cannot parse and succeeds when it finds no tests.
    if grep -q "SCRIPT ERROR\|Parse Error" "$logs/$suite"; then
        echo "error: the $suite suite contains broken scripts" >&2
        status=1
    fi
    if grep -q "^Passing Tests" "$logs/$suite"; then
        suites_with_tests=$((suites_with_tests + 1))
    fi
done

# With options such as a name filter, one of the suites may have no match.
required=$(($# == 0 ? ${#suites[@]} : 1))
if ((suites_with_tests < required)); then
    echo "error: tests passed in $suites_with_tests suites, expected at least $required" >&2
    status=1
fi
exit "$status"
