#!/bin/sh
# Builds the greeter directory: the installed caelestia-shell, minus its entry point, with the
# compatibility patches applied and our overlay copied on top. Used by install.sh (overlay from
# the git checkout) and refresh.sh (overlay from the previous build).
#
# Usage: build-greeter.sh BASE OVERLAY DST
#   BASE     caelestia-shell's directory, e.g. /etc/xdg/quickshell/caelestia
#   OVERLAY  a directory laid out like the installed greeter; only our own files are read from it:
#            modules/greeter shell.qml hyprland.lua local.lua (optional) and the scripts
#   DST      where the greeter goes; it is built beside it first and swapped in at the end, so a
#            failed build leaves the previous greeter in place
set -eu

[ $# -eq 3 ] || { echo "usage: $0 BASE OVERLAY DST" >&2; exit 2; }
base=$1 overlay=$2 dst=$3

for f in modules/greeter shell.qml hyprland.lua greeter-session.sh session-launch.sh; do
    [ -e "$overlay/$f" ] || { echo "build-greeter: $overlay/$f is missing" >&2; exit 1; }
done

new=$dst.new
old=$dst.old
rm -rf "$new" "$old"
cp -r "$base" "$new"
rm -f "$new/shell.qml"

# patch FILE... SED-EXPR PATTERN: apply a sed edit to caelestia-shell's files, and say so when
# PATTERN is not found (upstream changed that code, so the edit does nothing) instead of
# failing silently.
patch() {
    expr=$1 pattern=$2
    shift 2
    if grep -qs -- "$pattern" "$@"; then
        sed -i "$expr" "$@"
    else
        echo "warning: patch '$pattern' did not match; caelestia-shell may have changed it." >&2
    fi
}

# The lock widgets type their pam property as Pam; GreetAuth is a duck-typed stand-in
patch 's/property Pam pam/property var pam/' 'property Pam pam' "$new"/modules/lock/*.qml "$new"/modules/lock/center/*.qml
# The field is capped at 80% of the column, which is narrower than the placeholder in
# Caelestia's wide font; let the cap grow to fit it
patch 's/const w = centerWidth \* 0\.8;/const w = Math.max(centerWidth * 0.8, inputField.placeholderWidth + iconWrapper.implicitWidth + enterButton.implicitWidth + input.spacing * 2 + Tokens.padding.medium * 2);/' 'const w = centerWidth \* 0\.8;' "$new/modules/lock/center/PasswordInput.qml"
# ...and its measured width comes out slightly short of the rendered text
patch 's/inputField\.placeholderWidth/(inputField.placeholderWidth * 1.1)/g' 'inputField\.placeholderWidth' "$new/modules/lock/center/PasswordInput.qml"

cp -r "$overlay/modules/greeter" "$new/modules/"
install -m 644 "$overlay/shell.qml" "$overlay/hyprland.lua" "$new/"
if [ -f "$overlay/local.lua" ]; then
    install -m 644 "$overlay/local.lua" "$new/local.lua"
fi
for f in sync.sh scan-sessions.sh greeter-session.sh check-compat.sh build-greeter.sh refresh.sh session-launch.sh; do
    if [ -f "$overlay/$f" ]; then
        install -m 755 "$overlay/$f" "$new/$f"
    fi
done
chmod -R a+rX "$new"

# Swap in
if [ -d "$dst" ]; then
    mv "$dst" "$old"
fi
if ! mv "$new" "$dst"; then
    if [ -d "$old" ]; then
        mv "$old" "$dst"
    fi
    echo "build-greeter: could not replace $dst" >&2
    exit 1
fi
rm -rf "$old"
