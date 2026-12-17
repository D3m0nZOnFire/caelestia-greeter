#!/bin/sh
# session-launch.sh: the session runs unchanged, but its console output goes to a log file.
. "$(dirname "$0")/lib.sh"
root=$(cd "$(dirname "$0")/.." && pwd)
script=$root/session-launch.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/fake-session" <<'EOS'
#!/bin/sh
echo "Welcome to Hyprland!"
echo "an error line" >&2
for a in "$@"; do echo "arg=$a"; done
exit "${FAKE_EXIT:-0}"
EOS
chmod +x "$tmp/fake-session"

echo "-- the output goes to the log, not the screen"
screen=$(HOME="$tmp/home" XDG_CACHE_HOME="$tmp/cache" sh "$script" "$tmp/fake-session" --flag "two words" 2>&1)
check "nothing is printed on the screen" "" "$screen"
log=$(cat "$tmp/cache/caelestia-greeter-session.log")
check_contains "stdout is in the log" "Welcome to Hyprland!" "$log"
check_contains "stderr is in the log" "an error line" "$log"
check_contains "arguments arrive unchanged" "arg=--flag" "$log"
check_contains "also arguments with spaces" "arg=two words" "$log"

echo "-- the exit status passes through"
FAKE_EXIT=3 HOME="$tmp/home" XDG_CACHE_HOME="$tmp/cache" sh "$script" "$tmp/fake-session" >/dev/null 2>&1
check "the session's exit status is kept" "3" "$?"

echo "-- the log is replaced at each login"
HOME="$tmp/home" XDG_CACHE_HOME="$tmp/cache" sh "$script" "$tmp/fake-session" one >/dev/null 2>&1
check "the old log content is gone" "0" "$(grep -c 'arg=two words' "$tmp/cache/caelestia-greeter-session.log")"

echo "-- the cache directory defaults to ~/.cache"
env -u XDG_CACHE_HOME HOME="$tmp/home" sh "$script" "$tmp/fake-session" >/dev/null 2>&1
[ -f "$tmp/home/.cache/caelestia-greeter-session.log" ] && made=yes || made=no
check "the log is created under HOME" "yes" "$made"

echo "-- an unwritable cache must not stop the login"
: > "$tmp/not-a-dir"
screen=$(FAKE_EXIT=0 HOME="$tmp/home" XDG_CACHE_HOME="$tmp/not-a-dir" sh "$script" "$tmp/fake-session" 2>&1)
code=$?
check "the session still runs" "0" "$code"
check "and its output is discarded, not shown" "" "$screen"

finish
