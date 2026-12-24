#!/bin/bash

# Bind Super + Ctrl + C to the Eyedropper color picker (idempotent).
# The shortcut starts a screen pick, then opens Eyedropper on that color
# so HEX, RGB, and the other formats are visible.

set -e

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT="$DIR/eyedropper.sh"
APP_ID="com.github.finefindus.eyedropper"
BINDING_PATH="/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/eyedropper/"
SHORTCUT="<Super><Primary>c"

pick_color() {
    python3 - "$APP_ID" <<'PY'
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

app_id = sys.argv[1]
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
loop = GLib.MainLoop()
picked = {"response": 1, "color": None}

token = f"eyedropper{GLib.get_real_time()}"
sender = bus.get_unique_name()[1:].replace(".", "_")
request_path = f"/org/freedesktop/portal/desktop/request/{sender}/{token}"


def on_response(_conn, _sender, _path, _iface, _signal, params):
    response, results = params.unpack()
    picked["response"] = response
    if response == 0:
        picked["color"] = results.get("color")
    loop.quit()


bus.signal_subscribe(
    "org.freedesktop.portal.Desktop",
    "org.freedesktop.portal.Request",
    "Response",
    request_path,
    None,
    Gio.DBusSignalFlags.NONE,
    on_response,
)

bus.call_sync(
    "org.freedesktop.portal.Desktop",
    "/org/freedesktop/portal/desktop",
    "org.freedesktop.portal.Screenshot",
    "PickColor",
    GLib.Variant("(sa{sv})", ("", {"handle_token": GLib.Variant("s", token)})),
    GLib.VariantType.new("(o)"),
    Gio.DBusCallFlags.NONE,
    -1,
    None,
)
loop.run()

if picked["response"] != 0 or not picked["color"]:
    raise SystemExit(0)

red, green, blue = (max(0, min(255, round(channel * 255))) for channel in picked["color"])
hex_color = f"#{red:02x}{green:02x}{blue:02x}"

bus.call_sync(
    f"{app_id}.SearchProvider",
    f"/{app_id.replace('.', '/')}/SearchProvider",
    "org.gnome.Shell.SearchProvider2",
    "ActivateResult",
    GLib.Variant("(sasu)", (hex_color, [hex_color], 0)),
    None,
    Gio.DBusCallFlags.NONE,
    -1,
    None,
)
PY
}

bind_shortcut() {
    if ! flatpak info "$APP_ID" >/dev/null 2>&1; then
        echo "Eyedropper ($APP_ID) is not installed."
        exit 1
    fi

    python3 - "$BINDING_PATH" "$SCRIPT" "$SHORTCUT" <<'PY'
import sys

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio

binding_path, script, shortcut = sys.argv[1:]
media_keys = Gio.Settings.new("org.gnome.settings-daemon.plugins.media-keys")
current = list(media_keys.get_strv("custom-keybindings"))
if binding_path not in current:
    current.append(binding_path)
    media_keys.set_strv("custom-keybindings", current)

binding = Gio.Settings.new_with_path(
    "org.gnome.settings-daemon.plugins.media-keys.custom-keybinding",
    binding_path,
)
binding.set_string("name", "Pick color with Eyedropper")
binding.set_string("command", f"{script} pick")
binding.set_string("binding", shortcut)
PY

    echo "Bound Super + Ctrl + C to Eyedropper."
}

case "${1:-bind}" in
    pick) pick_color ;;
    bind) bind_shortcut ;;
    *)
        echo "Usage: $0 [bind|pick]"
        exit 1
        ;;
esac
