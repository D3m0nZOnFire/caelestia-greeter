#!/bin/sh
# greetd's default_session command: runs the graphical greeter, and if that fails to
# start (broken update, missing GPU access, ...) falls back to a plain text login
# instead of leaving you at a blank screen with greetd restarting in a loop.
#
# "Failed" means the greeter quit without anyone logging in. A successful login makes the
# greeter create <cache>/login-ok just before it hands over to greetd; this script removes that
# file before starting the greeter, so its existence means a login happened during this run.
#
# Overrides, mainly for testing: CAELESTIA_GREETER_CACHE, CAELESTIA_GREETER_DIR.

dir=${CAELESTIA_GREETER_DIR:-/etc/caelestia-greeter}
cache=${CAELESTIA_GREETER_CACHE:-/var/cache/caelestia-greeter}

export XDG_CACHE_HOME=$cache
export XDG_DATA_HOME=$cache/data
export XDG_STATE_HOME=$cache/state

ok=$cache/login-ok
rm -f "$ok"

start-hyprland -- --config "$dir/hyprland.lua"

# Logged in: let greetd start the session
if [ -e "$ok" ]; then
    exit 0
fi

{
    echo
    echo "caelestia-greeter: the graphical login screen did not start, using a text login."
    echo "Why: $cache/greeter.log"
    echo
} >&2

if command -v agreety >/dev/null 2>&1; then
    exec agreety --cmd /bin/bash
fi

echo "caelestia-greeter: agreety not found, cannot offer a text login." >&2
exit 1
