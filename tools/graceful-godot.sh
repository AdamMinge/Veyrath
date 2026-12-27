#!/usr/bin/env bash
# Runs a Godot command so that SIGTERM and SIGINT shut it down gracefully.
#
# Godot terminates immediately on these signals without running any script code.
# This wrapper traps them and creates the file that the application's
# ShutdownFileWatcher polls for. It exits with Godot's exit code.
#
# Usage: tools/graceful-godot.sh <godot> [arguments...]
set -uo pipefail

request_dir="$(mktemp -d)"
trap 'rm -rf "$request_dir"' EXIT
export VEYRATH_SHUTDOWN_FILE="$request_dir/requested"
trap 'touch "$VEYRATH_SHUTDOWN_FILE"' TERM INT

# As a background job, Godot does not receive the terminal's Ctrl+C itself.
"$@" &
child=$!

# A trapped signal interrupts `wait`, so wait until the process is really gone.
wait "$child"
while kill -0 "$child" 2>/dev/null; do
    wait "$child"
done
wait "$child"
exit $?
