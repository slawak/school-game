#!/bin/sh
# Use a native Godot 4 editor when available, or the Steam Deck's Flatpak.
set -eu

godot_bin=${GODOT_BIN:-${GODOT:-}}
if [ -n "$godot_bin" ]; then
    exec "$godot_bin" "$@"
fi

for godot_bin in godot4 godot; do
    if command -v "$godot_bin" >/dev/null 2>&1; then
        exec "$godot_bin" "$@"
    fi
done

godot_app=org.godotengine.Godot
if command -v flatpak >/dev/null 2>&1 && flatpak info "$godot_app" >/dev/null 2>&1; then
    if [ "${AFTER_CLASS_GODOT_TEST:-}" = 1 ]; then
        # Flatpak resets XDG_DATA_HOME, and each sandbox gets a private /tmp.
        exec flatpak run --env=XDG_DATA_HOME=/tmp/after-class-qa "$godot_app" "$@"
    fi
    exec flatpak run "$godot_app" "$@"
fi

printf '%s\n' 'Godot 4 not found. Install org.godotengine.Godot from Discover, or set GODOT=/path/to/godot.' >&2
exit 127
