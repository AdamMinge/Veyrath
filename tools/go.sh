#!/usr/bin/env bash
# Runs a Go command for the backend in the pinned toolchain container, for
# example: tools/go.sh mod tidy
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

in_go_container go "$@"
