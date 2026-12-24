#!/bin/bash
#
# Framework power-button LED quick-settings toggle.
# Upstream metadata stops at GNOME 50; the extension uses the stable
# Quick Settings API, so on a newer Shell we declare the running version.

set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=gnome-extension.sh
source "$DIR/gnome-extension.sh"

UUID="fw-battery-led@framework.local"
EXT_DIR="$(extension_dir "$UUID")"
GNOME_VERSION="$(gnome_shell_major)"
RULE_DEST="/etc/udev/rules.d/60-framework-power-led.rules"
RULE_URL="https://raw.githubusercontent.com/T4rg3n/fw-gnome-battery-led/main/60-framework-power-led.rules"

if [ -z "$GNOME_VERSION" ]; then
    echo "Could not detect GNOME Shell version."
    exit 1
fi

if [ ! -f "$EXT_DIR/metadata.json" ]; then
    echo "Power LED extension is not installed."
    echo "Build it once with ./build.sh from https://github.com/T4rg3n/fw-gnome-battery-led"
    exit 0
fi

if ! extension_supports_shell "$EXT_DIR" "$GNOME_VERSION"; then
    echo "Power LED extension does not list GNOME $GNOME_VERSION. Marking it compatible."
    stamp_shell_version "$EXT_DIR" "$GNOME_VERSION"
fi
fix_extension_perms "$EXT_DIR"

if [ ! -f "$RULE_DEST" ]; then
    tmp="$(mktemp)"
    curl -fsSL -o "$tmp" "$RULE_URL"
    sudo cp "$tmp" "$RULE_DEST"
    rm -f "$tmp"
    sudo udevadm control --reload-rules
    sudo udevadm trigger /sys/class/leds/chromeos:multicolor:power || true
    echo "Installed $RULE_DEST"
fi

if ! id -nG "$USER" | tr ' ' '\n' | grep -qx video; then
    sudo usermod -aG video "$USER"
    echo "Added $USER to group video. Log out and back in so it takes effect."
fi

gnome-extensions enable "$UUID"
echo "Extension '$UUID' enabled. Log out and back in for the quick-settings toggle."
