#!/usr/bin/env bash
# Installs the pinned third-party Godot addons, or verifies that the committed
# copies are identical to upstream.
#
# Usage: tools/vendor-addons.sh           replace game/addons/{gecs,gut}
#        tools/vendor-addons.sh --check   fail if they differ from upstream
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=tools/versions.env
source "$root/tools/versions.env"

mode="${1:-install}"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

# Fetching by commit hash means Git itself verifies the content.
fetch() { # <name> <repository> <commit>
    git init --quiet "$work_dir/$1"
    git -C "$work_dir/$1" fetch --quiet --depth 1 "$2" "$3"
    git -C "$work_dir/$1" -c advice.detachedHead=false checkout --quiet FETCH_HEAD
}

fetch gecs "$GECS_REPOSITORY" "$GECS_COMMIT" &
gecs_job=$!
fetch gut "$GUT_REPOSITORY" "$GUT_COMMIT" &
gut_job=$!
wait "$gecs_job"
wait "$gut_job"

mkdir "$work_dir/addons"
cp -R "$work_dir/gecs/addons/gecs" "$work_dir/gut/addons/gut" "$work_dir/addons/"
# Upstream's own release packages drop the tests too: they need gdUnit4.
rm -rf "$work_dir/addons/gecs/tests"

for addon in gecs gut; do
    if [[ "$mode" == "--check" ]]; then
        # Godot itself rewrites *.import files to match the engine version.
        diff --recursive --brief --exclude='*.import' \
            "$work_dir/addons/$addon" "$root/game/addons/$addon" || {
            echo "game/addons/$addon differs from the pinned upstream commit." >&2
            exit 1
        }
    else
        rm -rf "$root/game/addons/$addon"
        cp -R "$work_dir/addons/$addon" "$root/game/addons/$addon"
    fi
done
echo "Addons ($mode): GECS $GECS_VERSION, GUT $GUT_VERSION"
