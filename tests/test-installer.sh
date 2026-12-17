#!/bin/sh
# install.sh: the patch helper warns when a patch no longer matches, and everything the greeter
# runs is actually installed (the usual way to break a release is forgetting an install line).
. "$(dirname "$0")/lib.sh"
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "-- the patch helper"
sed -n '/^patch() {/,/^}/p' "$root/build-greeter.sh" > "$tmp/patch-fn.sh"
check "the helper was found in build-greeter.sh" "1" "$(grep -c '^patch() {' "$tmp/patch-fn.sh")"

printf 'property Pam pam\nother line\n' > "$tmp/a.qml"
printf 'required property Pam pam\n' > "$tmp/b.qml"
printf 'nothing relevant here\n' > "$tmp/c.qml"

# shellcheck disable=SC1091
out=$(. "$tmp/patch-fn.sh"; patch 's/property Pam pam/property var pam/' 'property Pam pam' "$tmp/a.qml" "$tmp/b.qml" 2>&1)
check "a matching patch is silent" "" "$out"
check "and edits the first file" "property var pam
other line" "$(cat "$tmp/a.qml")"
check "and the second" "required property var pam" "$(cat "$tmp/b.qml")"

# shellcheck disable=SC1091
out=$(. "$tmp/patch-fn.sh"; patch 's/property Pam pam/property var pam/' 'property Pam pam' "$tmp/c.qml" 2>&1)
check_contains "a patch that does not match warns" "did not match" "$out"
check "and leaves the file alone" "nothing relevant here" "$(cat "$tmp/c.qml")"

echo "-- installed files"
installer=$(cat "$root/install.sh")
for f in scan-sessions.sh greeter-session.sh sync.sh check-compat.sh build-greeter.sh refresh.sh session-launch.sh; do
    check_contains "install.sh stages $f" "$f" "$installer"
done
check_contains "install.sh stages the greeter overlay" '/modules' "$installer"
check_contains "install.sh builds through build-greeter.sh" 'build-greeter.sh' "$installer"
check_contains "install.sh offers the pacman hook" '--pacman-hook' "$installer"
check_contains "install.sh runs the compatibility check" 'check-compat.sh' "$installer"

echo "-- references between files"
command=$(sed -n 's/^command = "\(.*\)"/\1/p' "$root/greetd/config.toml")
check "greetd runs the wrapper from /etc/caelestia-greeter" "/etc/caelestia-greeter/greeter-session.sh" "$command"
check_contains "GreetAuth.qml launches sessions through session-launch.sh" 'session-launch.sh' "$(cat "$root/modules/greeter/GreetAuth.qml")"
check_contains "GreetAuth.qml runs scan-sessions.sh" 'scan-sessions.sh' "$(cat "$root/modules/greeter/GreetAuth.qml")"

echo "-- scripts are executable and parse"
for f in install.sh build-greeter.sh refresh.sh session-launch.sh check-compat.sh smoke-test.sh scan-sessions.sh greetd/greeter-session.sh sync.sh; do
    [ -x "$root/$f" ] && perms=executable || perms="not executable"
    check "$f is executable" "executable" "$perms"
    if sh -n "$root/$f" 2> "$tmp/syntax"; then syntax=ok; else syntax=$(cat "$tmp/syntax"); fi
    check "$f has valid syntax" "ok" "$syntax"
done

finish
