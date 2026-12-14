#!/bin/sh
# Loads the installed greeter for a few seconds inside your current Wayland session and says
# whether its configuration loads. The greeter appears briefly over your screen; nothing is
# changed and no one is logged in. Run it as your normal user (not with sudo) after install.sh.
#
# Usage: smoke-test.sh [seconds]    (default 6)

dir=${CAELESTIA_GREETER_DIR:-/etc/caelestia-greeter}
home=${CAELESTIA_GREETER_HOME:-/var/lib/caelestia-greeter-sync}
cache=${CAELESTIA_GREETER_CACHE:-${TMPDIR:-/tmp}/caelestia-greeter-smoke}
seconds=${1:-6}

if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    echo "smoke-test: run this inside a Wayland session (WAYLAND_DISPLAY is not set)." >&2
    exit 2
fi
[ -f "$dir/shell.qml" ] || { echo "smoke-test: $dir/shell.qml not found; run install.sh first." >&2; exit 2; }
mkdir -p "$cache"

out=$(timeout "$seconds" env -u XDG_STATE_HOME -u XDG_DATA_HOME -u XDG_CONFIG_HOME \
    HOME="$home" XDG_CACHE_HOME="$cache" qs -p "$dir/shell.qml" 2>&1)

if printf '%s\n' "$out" | grep -q 'Failed to load configuration'; then
    echo "smoke-test: FAILED, the greeter does not load:" >&2
    printf '%s\n' "$out" | grep -E 'ERROR|caused by' >&2
    exit 1
fi

echo "smoke-test: ok, the greeter loaded."
printf '%s\n' "$out" | grep -E 'ERROR' >&2 || true
exit 0
