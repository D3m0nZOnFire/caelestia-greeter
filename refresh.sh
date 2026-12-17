#!/bin/sh
# Rebuilds /etc/caelestia-greeter from the currently installed caelestia-shell, keeping our
# own files and local.lua. The pacman hook runs this after caelestia-shell is installed or
# upgraded, so the greeter follows upstream without a manual `sudo ./install.sh`.
#
# If the new caelestia-shell is not compatible, the working greeter is left exactly as it was.
# Always exits 0, so a pacman transaction is never reported as failed because of the greeter.
#
# Overrides, for testing: CAELESTIA_GREETER_DIR, CAELESTIA_SHELL_DIR.

dst=${CAELESTIA_GREETER_DIR:-/etc/caelestia-greeter}
base=${CAELESTIA_SHELL_DIR:-/etc/xdg/quickshell/caelestia}

[ -d "$dst" ] || exit 0

echo "caelestia-greeter: checking the greeter against the new caelestia-shell..."

if ! sh "$dst/check-compat.sh" "$base"; then
    echo "caelestia-greeter: NOT updated. The greeter that was installed before is unchanged and" >&2
    echo "  keeps using its own copy of caelestia-shell. It needs a new version of this project;" >&2
    echo "  see https://github.com/Twee4/caelestia-greeter" >&2
    exit 0
fi

if sh "$dst/build-greeter.sh" "$base" "$dst" "$dst"; then
    echo "caelestia-greeter: updated."
else
    echo "caelestia-greeter: the update failed; the previous greeter is unchanged." >&2
fi
exit 0
