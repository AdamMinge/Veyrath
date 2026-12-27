#!/usr/bin/env bash
# Succeeds while the game server's UDP port is bound. The server binds it only
# after the simulation has started.
set -euo pipefail

port_hex="$(printf '%04X' "${VEYRATH_SERVER_PORT:-7777}")"
grep --quiet --no-messages ":$port_hex " /proc/net/udp /proc/net/udp6
