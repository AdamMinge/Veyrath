#!/usr/bin/env bash
# Runs all static checks. They are independent and run at the same time.
#
# Usage: tools/lint.sh          check everything
#        tools/lint.sh --fix    reformat Go and GDScript code instead
#
# The check_* functions are called by name:
# shellcheck disable=SC2329
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$root"

gdscript_dirs=(game/client game/server game/shared game/tests)
mapfile -t shell_scripts < <(find tools tests infrastructure -name '*.sh' | sort)
mapfile -t dockerfiles < <(find infrastructure -name '*.Dockerfile' | sort)

in_container() { # <docker run arguments...>
    docker run --rm --user "$(id -u):$(id -g)" --volume "$root:/repo:ro" --workdir /repo "$@"
}

build_gdtoolkit() {
    docker build --quiet --tag veyrath/gdtoolkit \
        --file infrastructure/docker/gdtoolkit.Dockerfile infrastructure/docker >/dev/null
}

if [[ "${1:-}" == "--fix" ]]; then
    build_gdtoolkit
    docker run --rm --user "$(id -u):$(id -g)" --volume "$root:/repo" --workdir /repo \
        veyrath/gdtoolkit gdformat "${gdscript_dirs[@]}"
    in_go_container gofmt -w .
    exit
fi

check_go() {
    # shellcheck disable=SC2016 # Expanded by the shell inside the container.
    in_go_container bash -c '
        unformatted="$(gofmt -l .)"
        [[ -z "$unformatted" ]] || { echo "gofmt needed: $unformatted"; exit 1; }
        go vet ./... && go mod tidy -diff && go mod verify'
}

check_gdscript() {
    build_gdtoolkit
    in_container veyrath/gdtoolkit gdformat --check "${gdscript_dirs[@]}"
    in_container veyrath/gdtoolkit gdlint "${gdscript_dirs[@]}"
}

check_shell() {
    in_container "$SHELLCHECK_IMAGE" --external-sources --source-path=SCRIPTDIR \
        --source-path=. "${shell_scripts[@]}"
}

check_dockerfiles() {
    in_container "$HADOLINT_IMAGE" hadolint "${dockerfiles[@]}"
}

check_workflows() {
    in_container "$ACTIONLINT_IMAGE" -color .github/workflows/*.yml
}

check_compose() {
    POSTGRES_PASSWORD=lint docker compose --env-file .env.example config --quiet
}

check_addons() {
    tools/vendor-addons.sh --check
}

logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT
checks=(go gdscript shell dockerfiles workflows compose addons)
declare -A jobs
for check in "${checks[@]}"; do
    (set -e; "check_$check") >"$logs/$check" 2>&1 &
    jobs[$check]=$!
done

status=0
for check in "${checks[@]}"; do
    if wait "${jobs[$check]}"; then
        echo "ok - $check"
    else
        echo "FAILED - $check"
        cat "$logs/$check"
        status=1
    fi
done
exit "$status"
