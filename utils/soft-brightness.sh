#!/bin/bash
#
# Soft Brightness Plus. The copy on extensions.gnome.org (v27) stops at
# GNOME 50 and crashes on 51: ui/pointerWatcher.js was removed. Upstream
# publishes a fixed build as a GitHub release before review catches up.

set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=gnome-extension.sh
source "$DIR/gnome-extension.sh"

UUID="soft-brightness-plus@joelkitching.com"
EXT_DIR="$(extension_dir "$UUID")"
GNOME_VERSION="$(gnome_shell_major)"
REPO="jkitching/soft-brightness-plus"

if [ -z "$GNOME_VERSION" ]; then
    echo "Could not detect GNOME Shell version."
    exit 1
fi

needs_install=1
if [ -f "$EXT_DIR/metadata.json" ] && extension_supports_shell "$EXT_DIR" "$GNOME_VERSION"; then
    # v54+ imports pointerWatcher only on older shells. A static import crashes GNOME 51.
    if ! grep -q "import \* as PointerWatcher from 'resource:///org/gnome/shell/ui/pointerWatcher.js'" "$EXT_DIR/extension.js"; then
        echo "Soft Brightness Plus already supports GNOME $GNOME_VERSION."
        needs_install=0
    fi
fi

if [ "$needs_install" -eq 1 ]; then
    echo "Installing Soft Brightness Plus for GNOME $GNOME_VERSION..."
    ASSET_URL=$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" \
        | python3 -c "
import sys, json
data = json.load(sys.stdin)
for asset in data.get('assets', []):
    name = asset.get('name', '')
    if name.endswith('.shell-extension.zip'):
        print(asset['browser_download_url'])
        break
else:
    sys.exit(1)
")
    TMPZIP=$(mktemp --suffix=.zip)
    trap 'rm -f "$TMPZIP"' EXIT
    curl -fsSL -o "$TMPZIP" "$ASSET_URL"
    gnome-extensions install --force "$TMPZIP"
fi

fix_extension_perms "$EXT_DIR"
gnome-extensions enable "$UUID"
echo "Soft Brightness Plus enabled. Log out and back in for the slider."
