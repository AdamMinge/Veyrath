#!/usr/bin/env bash
# Downloads the pinned official Godot build, verifies its checksum and installs
# it as <directory>/godot.
#
# Usage: tools/install-godot.sh <directory>
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=tools/versions.env
source "$script_dir/versions.env"

target_dir="${1:?usage: install-godot.sh <directory>}"

case "$(uname -s)-$(uname -m)" in
    Linux-x86_64)
        asset="Godot_v${GODOT_RELEASE}_linux.x86_64"
        checksum="$GODOT_SHA512_X86_64"
        ;;
    Linux-aarch64 | Linux-arm64)
        asset="Godot_v${GODOT_RELEASE}_linux.arm64"
        checksum="$GODOT_SHA512_ARM64"
        ;;
    *)
        echo "Automatic installation supports Linux x86_64 and arm64 only." >&2
        echo "Install Godot $GODOT_RELEASE manually and set GODOT=/path/to/godot." >&2
        exit 1
        ;;
esac

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

echo "Downloading Godot $GODOT_RELEASE"
curl --fail --silent --show-error --location --retry 3 \
    --output "$work_dir/godot.zip" \
    "https://github.com/godotengine/godot/releases/download/$GODOT_RELEASE/$asset.zip"
echo "$checksum  $work_dir/godot.zip" | sha512sum --check --quiet
unzip -q "$work_dir/godot.zip" "$asset" -d "$work_dir"

mkdir -p "$target_dir"
install -m 0755 "$work_dir/$asset" "$target_dir/godot"
echo "Installed $target_dir/godot"
