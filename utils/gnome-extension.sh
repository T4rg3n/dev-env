#!/bin/bash
# Helpers sourced by the GNOME extension installers.

gnome_shell_major() {
    gnome-shell --version 2>/dev/null | grep -oP '\d+' | head -1
}

extension_dir() {
    echo "${HOME}/.local/share/gnome-shell/extensions/$1"
}

extension_supports_shell() {
    local dir="$1" major="$2"
    [ -f "$dir/metadata.json" ] || return 1
    python3 -c '
import json, sys
meta = json.load(open(sys.argv[1]))
versions = [str(v) for v in meta.get("shell-version", [])]
sys.exit(0 if sys.argv[2] in versions else 1)
' "$dir/metadata.json" "$major"
}

# Upstream often lags a new Shell release by a metadata bump only.
# GNOME refuses to load an extension whose shell-version list omits the
# running major, which is what "OUT OF DATE" means after a Fedora upgrade.
stamp_shell_version() {
    local dir="$1" major="$2"
    python3 -c '
import json, sys
path, ver = sys.argv[1], sys.argv[2]
with open(path) as f:
    meta = json.load(f)
versions = [str(v) for v in meta.get("shell-version", [])]
if ver in versions:
    print(f"metadata already lists GNOME {ver}")
    raise SystemExit(0)
versions.append(ver)
meta["shell-version"] = versions
with open(path, "w") as f:
    json.dump(meta, f, indent=2)
    f.write("\n")
print(f"Added GNOME {ver} to {path}")
print("No upstream build lists this Shell yet; the installed copy was marked compatible.")
' "$dir/metadata.json" "$major"
}

fix_extension_perms() {
    local dir="$1"
    if [ -d "$dir" ]; then
        chmod -R u+rwX,go+rX "$dir"
    fi
}
