#!/bin/sh
# Checks that the installed caelestia-shell still provides what the greeter borrows from it.
# install.sh runs this before it replaces anything, so an incompatible caelestia-shell update
# is caught at install time rather than at the next boot.
#
# Usage: check-compat.sh [caelestia-shell dir]   (default /etc/xdg/quickshell/caelestia)
# Exit status: 0 compatible, 1 something the greeter needs is missing.

base=${1:-/etc/xdg/quickshell/caelestia}
min=2.6.0
ok=1

fail() {
    echo "  incompatible: $*" >&2
    ok=0
}

# Version, when caelestia-shell came from pacman
ver=$(pacman -Q caelestia-shell 2>/dev/null | awk '{print $2}')
if [ -n "$ver" ] && command -v vercmp >/dev/null 2>&1; then
    [ "$(vercmp "$ver" "$min")" -ge 0 ] || fail "caelestia-shell $ver is older than $min, which this greeter needs"
fi

# Files the greeter loads or patches
for f in \
    "assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf" \
    assets/pam.d \
    modules/lock/Pam.qml \
    modules/lock/center/PasswordInput.qml \
    modules/lock/center/InputField.qml \
    modules/lock/center/StateMessage.qml; do
    [ -e "$base/$f" ] || fail "$f is missing"
done

# GreetAuth.qml imitates the lock screen's Pam object; the widgets read these members
for name in passwd fprint face; do
    grep -Eq "property alias $name[: ]" "$base/modules/lock/Pam.qml" 2>/dev/null \
        || fail "modules/lock/Pam.qml has no '$name' (GreetAuth.qml has to provide it)"
done

if [ "$ok" -eq 1 ]; then
    echo "caelestia-shell looks compatible${ver:+ ($ver)}."
    exit 0
fi
exit 1
