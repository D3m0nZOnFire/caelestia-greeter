#!/bin/sh
# greetd's default_session command: runs the graphical greeter, and if that fails to
# start (broken update, missing GPU access, ...) falls back to a plain text login
# instead of leaving you at a blank screen with greetd restarting in a loop.
#
# "Failed" means the greeter quit without anyone logging in. A successful login makes the
# greeter write <cache>/last-user just before it hands over to greetd, so that file being
# newer than the start marker below is the sign that it worked.
#
# Overrides, mainly for testing: CAELESTIA_GREETER_CACHE, CAELESTIA_GREETER_DIR.

dir=${CAELESTIA_GREETER_DIR:-/etc/caelestia-greeter}
cache=${CAELESTIA_GREETER_CACHE:-/var/cache/caelestia-greeter}

export XDG_CACHE_HOME=$cache
export XDG_DATA_HOME=$cache/data
export XDG_STATE_HOME=$cache/state

started=$cache/greeter-started
touch "$started" 2>/dev/null

start-hyprland -- --config "$dir/hyprland.lua"

# Logged in (the greeter wrote last-user after the marker): let greetd start the session
# shellcheck disable=SC3013 # -nt is not POSIX but dash and busybox both have it
if [ "$cache/last-user" -nt "$started" ]; then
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
