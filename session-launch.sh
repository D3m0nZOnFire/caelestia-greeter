#!/bin/sh
# Starts the chosen session with its console output going to a log file instead of the screen.
# Without this, Hyprland (and others) print their logo and start-up lines on the text console
# between the greeter closing and the desktop appearing.
#
# Usage: session-launch.sh COMMAND [ARGS...]
# The log is ~/.cache/caelestia-greeter-session.log (overwritten at every login); look there
# when a session fails to start. If it cannot be written, the output is discarded instead.

dir=${XDG_CACHE_HOME:-$HOME/.cache}
log=$dir/caelestia-greeter-session.log

if mkdir -p "$dir" 2>/dev/null && : > "$log" 2>/dev/null; then
    exec "$@" > "$log" 2>&1
fi
exec "$@" > /dev/null 2>&1
