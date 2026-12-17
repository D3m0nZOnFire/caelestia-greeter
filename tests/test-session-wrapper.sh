#!/bin/sh
# greetd/greeter-session.sh: text-login fallback when the greeter quits without a login.
# start-hyprland and agreety are fakes, so nothing real is started.
. "$(dirname "$0")/lib.sh"
root=$(cd "$(dirname "$0")/.." && pwd)
script=$root/greetd/greeter-session.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/cache"
# A PATH with only our fakes, rm and sleep: a real agreety on the machine must not leak in
# (the real binaries by path: `command -v` can find a wrapper script on some machines)
for t in rm sleep; do
    for d in /usr/bin /bin; do
        if [ -x "$d/$t" ]; then ln -s "$d/$t" "$tmp/bin/$t"; break; fi
    done
done
cat > "$tmp/bin/agreety" <<EOF
#!/bin/sh
echo "\$*" > "$tmp/agreety.args"
EOF
chmod +x "$tmp/bin/agreety"

# run: executes the wrapper, prints "exit=N agreety=<args or none>"
run() {
    rm -f "$tmp/agreety.args"
    PATH="$tmp/bin" CAELESTIA_GREETER_CACHE="$tmp/cache" CAELESTIA_GREETER_DIR=/etc/caelestia-greeter \
        /bin/sh "$script" 2> "$tmp/stderr"
    code=$?
    if [ -f "$tmp/agreety.args" ]; then
        echo "exit=$code agreety=$(cat "$tmp/agreety.args")"
    else
        echo "exit=$code agreety=none"
    fi
}

echo "-- a successful login (the greeter creates login-ok)"
cat > "$tmp/bin/start-hyprland" <<EOF
#!/bin/sh
echo "\$*" > "$tmp/hypr.args"
echo ace > "$tmp/cache/login-ok"
EOF
chmod +x "$tmp/bin/start-hyprland"
check "hands over to greetd without fallback" "exit=0 agreety=none" "$(run)"
check "starts Hyprland with the greeter config" "-- --config /etc/caelestia-greeter/hyprland.lua" "$(cat "$tmp/hypr.args")"

echo "-- the greeter crashes, nobody ever logged in"
rm -f "$tmp/cache/login-ok"
printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/start-hyprland"
check "falls back to a text login" "exit=0 agreety=--cmd /bin/bash" "$(run)"
check_contains "tells the user why" "did not start" "$(cat "$tmp/stderr")"
check_contains "points at the log" "greeter.log" "$(cat "$tmp/stderr")"

echo "-- the greeter crashes, but a login record from an earlier run exists"
echo ace > "$tmp/cache/login-ok"
check "an old login-ok does not count as a login" "exit=0 agreety=--cmd /bin/bash" "$(run)"

echo "-- the greeter crashes and agreety is missing"
rm -f "$tmp/bin/agreety"
check "exits non-zero instead of hanging" "exit=1 agreety=none" "$(run)"
check_contains "says so" "agreety not found" "$(cat "$tmp/stderr")"

finish
