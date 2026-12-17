#!/bin/sh
# build-greeter.sh and refresh.sh (what the pacman hook runs): the greeter is rebuilt from a new
# caelestia-shell, keeps local.lua, and an incompatible or broken update leaves it untouched.
. "$(dirname "$0")/lib.sh"
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# A minimal caelestia-shell that passes check-compat.sh; $1 is a marker written into Pam.qml
make_shell() {
    d=$1
    rm -rf "$d"
    mkdir -p "$d/assets/google-sans-flex" "$d/assets/pam.d" "$d/modules/lock/center"
    : > "$d/assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf"
    printf '// %s\nproperty alias passwd: a\nproperty alias fprint: b\nproperty alias face: c\n' "$2" > "$d/modules/lock/Pam.qml"
    printf 'property Pam pam\n' > "$d/modules/lock/Lock.qml"
    printf 'const w = centerWidth * 0.8;\nx: inputField.placeholderWidth\n' > "$d/modules/lock/center/PasswordInput.qml"
    : > "$d/modules/lock/center/InputField.qml"
    : > "$d/modules/lock/center/StateMessage.qml"
    echo "shell entry" > "$d/shell.qml"
}

# Our overlay, laid out like the installed greeter
overlay=$tmp/overlay
mkdir -p "$overlay/modules/greeter"
echo greeter > "$overlay/modules/greeter/GreetAuth.qml"
echo "our shell.qml" > "$overlay/shell.qml"
echo "our hyprland" > "$overlay/hyprland.lua"
echo "user settings" > "$overlay/local.lua"
for f in sync.sh scan-sessions.sh check-compat.sh build-greeter.sh refresh.sh session-launch.sh; do cp "$root/$f" "$overlay/$f"; done
cp "$root/greetd/greeter-session.sh" "$overlay/greeter-session.sh"

# Fake pacman/vercmp so the version check does not depend on this machine
mkdir -p "$tmp/bin"
printf '#!/bin/sh\necho "caelestia-shell ${FAKE_VERSION:-2.6.0-1}"\n' > "$tmp/bin/pacman"
printf '#!/bin/sh\nprintf "%%s\\n%%s\\n" "$1" "$2" | sort -V | head -1 | { read -r low; if [ "$1" = "$2" ]; then echo 0; elif [ "$low" = "$1" ]; then echo -1; else echo 1; fi; }\n' > "$tmp/bin/vercmp"
chmod +x "$tmp/bin/pacman" "$tmp/bin/vercmp"
export PATH="$tmp/bin:$PATH"

echo "-- a first build from the git checkout layout"
make_shell "$tmp/shell" "version A"
sh "$root/build-greeter.sh" "$tmp/shell" "$overlay" "$tmp/dst" 2> "$tmp/err"
check "build succeeds quietly" "" "$(cat "$tmp/err")"
check "the shell's own entry point is gone, ours is used" "our shell.qml" "$(cat "$tmp/dst/shell.qml")"
check "shell files are copied" "// version A" "$(head -1 "$tmp/dst/modules/lock/Pam.qml")"
check "the greeter module is added" "greeter" "$(cat "$tmp/dst/modules/greeter/GreetAuth.qml")"
check "the pam type patch is applied" "property var pam" "$(cat "$tmp/dst/modules/lock/Lock.qml")"
check "local.lua is kept" "user settings" "$(cat "$tmp/dst/local.lua")"
for f in refresh.sh build-greeter.sh check-compat.sh session-launch.sh greeter-session.sh sync.sh scan-sessions.sh; do
    [ -x "$tmp/dst/$f" ] && perm=executable || perm="missing or not executable"
    check "$f is installed and executable" "executable" "$perm"
done
check "no temporary directories are left" "" "$(ls -d "$tmp"/dst.new "$tmp"/dst.old 2>/dev/null)"

echo "-- an update of caelestia-shell"
make_shell "$tmp/shell" "version B"
echo "edited by user" > "$tmp/dst/local.lua"
out=$(CAELESTIA_GREETER_DIR="$tmp/dst" CAELESTIA_SHELL_DIR="$tmp/shell" sh "$tmp/dst/refresh.sh" 2>&1)
check_contains "refresh reports the update" "updated" "$out"
check "the new shell files are used" "// version B" "$(head -1 "$tmp/dst/modules/lock/Pam.qml")"
check "local.lua edits survive" "edited by user" "$(cat "$tmp/dst/local.lua")"
check "the greeter module survives" "greeter" "$(cat "$tmp/dst/modules/greeter/GreetAuth.qml")"
check "the patch is applied again" "property var pam" "$(cat "$tmp/dst/modules/lock/Lock.qml")"

echo "-- an incompatible update"
make_shell "$tmp/shell" "version C"
rm "$tmp/shell/modules/lock/center/InputField.qml"
out=$(CAELESTIA_GREETER_DIR="$tmp/dst" CAELESTIA_SHELL_DIR="$tmp/shell" sh "$tmp/dst/refresh.sh" 2>&1)
code=$?
check "refresh still exits 0 (pacman must not fail)" "0" "$code"
check_contains "it says the greeter was not updated" "NOT updated" "$out"
check "the working greeter is untouched" "// version B" "$(head -1 "$tmp/dst/modules/lock/Pam.qml")"

echo "-- an old caelestia-shell version"
make_shell "$tmp/shell" "version D"
out=$(FAKE_VERSION=2.5.0-1 CAELESTIA_GREETER_DIR="$tmp/dst" CAELESTIA_SHELL_DIR="$tmp/shell" sh "$tmp/dst/refresh.sh" 2>&1)
check_contains "it is refused" "NOT updated" "$out"
check "and nothing changed" "// version B" "$(head -1 "$tmp/dst/modules/lock/Pam.qml")"

echo "-- a build that fails half way"
make_shell "$tmp/shell" "version E"
rm "$tmp/dst/modules/greeter/GreetAuth.qml" && rmdir "$tmp/dst/modules/greeter"
out=$(CAELESTIA_GREETER_DIR="$tmp/dst" CAELESTIA_SHELL_DIR="$tmp/shell" sh "$tmp/dst/refresh.sh" 2>&1)
code=$?
check "refresh exits 0" "0" "$code"
check_contains "it reports the failure" "failed" "$out"
check "the previous greeter stays" "// version B" "$(head -1 "$tmp/dst/modules/lock/Pam.qml")"

echo "-- nothing installed"
out=$(CAELESTIA_GREETER_DIR="$tmp/none" sh "$root/refresh.sh" 2>&1)
check "refresh without an installed greeter does nothing" "0:" "$?:$out"

echo "-- the pacman hook"
hook=$(cat "$root/pacman/caelestia-greeter.hook")
check_contains "triggers on caelestia-shell" "Target = caelestia-shell" "$hook"
check_contains "on install and upgrade" "Operation = Upgrade" "$hook"
check_contains "runs after the transaction" "When = PostTransaction" "$hook"
check_contains "runs refresh.sh from the greeter dir" "/etc/caelestia-greeter/refresh.sh" "$hook"
check "the hook never makes pacman fail" "1" "$(grep -c '|| true' "$root/pacman/caelestia-greeter.hook")"

finish
