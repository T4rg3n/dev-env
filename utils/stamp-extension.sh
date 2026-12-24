#!/bin/bash
#
# Mark an already-installed extension as compatible with the running GNOME
# Shell when upstream has not published a build for it. No-op if it is missing.

set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=gnome-extension.sh
source "$DIR/gnome-extension.sh"

UUID="${1:?usage: stamp-extension.sh <uuid>}"
EXT_DIR="$(extension_dir "$UUID")"
GNOME_VERSION="$(gnome_shell_major)"

if [ -z "$GNOME_VERSION" ]; then
    echo "Could not detect GNOME Shell version."
    exit 1
fi

if [ ! -f "$EXT_DIR/metadata.json" ]; then
    echo "Extension $UUID is not installed; skipping."
    exit 0
fi

if extension_supports_shell "$EXT_DIR" "$GNOME_VERSION"; then
    echo "Extension $UUID already supports GNOME $GNOME_VERSION."
else
    stamp_shell_version "$EXT_DIR" "$GNOME_VERSION"
fi
fix_extension_perms "$EXT_DIR"
gnome-extensions enable "$UUID"
