#!/bin/sh
# smoke-test.sh: reports whether the greeter loads. qs is a fake that prints canned output.
. "$(dirname "$0")/lib.sh"
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/etc"
: > "$tmp/etc/shell.qml"

# smoke [QS_SCRIPT_BODY]: runs the smoke test and prints its output followed by "exit=N"
smoke() {
    printf '#!/bin/sh\n%s\n' "$1" > "$tmp/bin/qs"
    chmod +x "$tmp/bin/qs"
    PATH="$tmp/bin:$PATH" WAYLAND_DISPLAY=wayland-test CAELESTIA_GREETER_DIR="$tmp/etc" \
        CAELESTIA_GREETER_CACHE="$tmp/cache" sh "$root/smoke-test.sh" 2 2>&1
    echo "exit=$?"
}

out=$(smoke 'echo "  INFO: Launching config"; echo "  WARN: harmless"')
check_contains "a greeter that loads is reported ok" "the greeter loaded" "$out"
check_contains "with exit 0" "exit=0" "$out"

out=$(smoke 'echo " ERROR: Failed to load configuration"; echo " ERROR:   caused by @shell.qml[5:1]: module \"modules\" is not installed"')
check_contains "a config that fails to load is reported" "FAILED" "$out"
check_contains "with the reason" "is not installed" "$out"
check_contains "and exit 1" "exit=1" "$out"

out=$(env -u WAYLAND_DISPLAY PATH="$tmp/bin:$PATH" CAELESTIA_GREETER_DIR="$tmp/etc" sh "$root/smoke-test.sh" 2 2>&1; echo "exit=$?")
check_contains "without a Wayland session it says so" "Wayland session" "$out"
check_contains "with exit 2" "exit=2" "$out"

out=$(WAYLAND_DISPLAY=wayland-test CAELESTIA_GREETER_DIR="$tmp/nowhere" sh "$root/smoke-test.sh" 2 2>&1; echo "exit=$?")
check_contains "without an installed greeter it says so" "run install.sh first" "$out"

finish
