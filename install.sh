#!/bin/sh
# Install the Caelestia greetd greeter. Run with sudo from this directory.
# Does NOT switch display managers; that is done separately (see end of output).
set -eu

[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }
src=$(cd "$(dirname "$0")" && pwd)
owner=${SUDO_USER:?run via sudo so the sync dir can be owned by your user}

# Greeter files: the installed Caelestia shell, minus its entry point, plus our overlay.
# Re-run after a caelestia-shell update to pick up upstream changes.
base=/etc/xdg/quickshell/caelestia
[ -d "$base" ] || { echo "caelestia-shell not found at $base" >&2; exit 1; }

# Refuse to replace a working greeter with one that cannot load on this caelestia-shell.
# Nothing has been changed at this point.
if ! sh "$src/check-compat.sh" "$base"; then
    if [ "${CAELESTIA_GREETER_FORCE:-0}" = 1 ]; then
        echo "Continuing anyway because CAELESTIA_GREETER_FORCE=1." >&2
    else
        echo "Nothing was changed. This greeter needs updating for your caelestia-shell;" >&2
        echo "set CAELESTIA_GREETER_FORCE=1 to install anyway." >&2
        exit 1
    fi
fi

pacman -S --needed --noconfirm greetd

dst=/etc/caelestia-greeter
saved=$(mktemp)
[ -f "$dst/local.lua" ] && cp "$dst/local.lua" "$saved"
rm -rf "$dst"
cp -r "$base" "$dst"
rm -f "$dst/shell.qml"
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
patch 's/property Pam pam/property var pam/' 'property Pam pam' "$dst"/modules/lock/*.qml "$dst"/modules/lock/center/*.qml
# The field is capped at 80% of the column, which is narrower than the placeholder in
# Caelestia's wide font; let the cap grow to fit it
patch 's/const w = centerWidth \* 0\.8;/const w = Math.max(centerWidth * 0.8, inputField.placeholderWidth + iconWrapper.implicitWidth + enterButton.implicitWidth + input.spacing * 2 + Tokens.padding.medium * 2);/' 'const w = centerWidth \* 0\.8;' "$dst/modules/lock/center/PasswordInput.qml"
# ...and its measured width comes out slightly short of the rendered text
patch 's/inputField\.placeholderWidth/(inputField.placeholderWidth * 1.1)/g' 'inputField\.placeholderWidth' "$dst/modules/lock/center/PasswordInput.qml"
cp -r "$src/modules/greeter" "$dst/modules/"
install -m 644 "$src/shell.qml" "$src/hyprland.lua" "$dst/"
install -m 755 "$src/sync.sh" "$src/scan-sessions.sh" "$src/greetd/greeter-session.sh" "$dst/"
# Machine-specific settings: ./local.lua wins, then the previous install's, then the example
if [ -f "$src/local.lua" ]; then
    install -m 644 "$src/local.lua" "$dst/local.lua"
elif [ -s "$saved" ]; then
    install -m 644 "$saved" "$dst/local.lua"
else
    sed "s/@USER@/$owner/" "$src/local.lua.example" > "$dst/local.lua"
fi
rm -f "$saved"
chmod -R a+rX "$dst"

# Theme sync units (enable per user: systemctl --user enable --now caelestia-greeter-sync.path)
install -m 644 "$src"/systemd/caelestia-greeter-sync.* /etc/systemd/user/

# Synced theme (written by the user, read by greeter) and greeter cache
install -d -o "$owner" -g "$owner" -m 755 /var/lib/caelestia-greeter-sync
install -d -o greeter -g greeter -m 755 /var/cache/caelestia-greeter
usermod -aG video,input greeter

# greetd config + PAM (same keyring unlock as SDDM had)
[ -f /etc/greetd/config.toml ] && cp -n /etc/greetd/config.toml /etc/greetd/config.toml.orig
install -m 644 "$src/greetd/config.toml" /etc/greetd/config.toml
[ -f /etc/pam.d/greetd ] && cp -n /etc/pam.d/greetd /etc/pam.d/greetd.orig
cat > /etc/pam.d/greetd <<'EOF'
#%PAM-1.0

auth        include     system-login
-auth       optional    pam_gnome_keyring.so

account     include     system-login

password    include     system-login
-password   optional    pam_gnome_keyring.so    use_authtok

session     optional    pam_keyinit.so          force revoke
session     include     system-login
-session    optional    pam_gnome_keyring.so    auto_start
EOF

echo
echo "Enable the theme sync as your user (once):"
echo "  systemctl --user enable --now caelestia-greeter-sync.path && systemctl --user start caelestia-greeter-sync.service"
echo "Installed. To switch from SDDM to greetd (takes effect on reboot):"
echo "  sudo systemctl disable sddm && sudo systemctl enable greetd"
echo "To go back from a TTY (Ctrl+Alt+F2):"
echo "  sudo systemctl disable greetd && sudo systemctl enable sddm"
echo "Optional: check that the greeter loads, as your normal user in a Wayland session:"
echo "  $src/smoke-test.sh"
echo "If the graphical greeter ever fails to start, greetd falls back to a text login;"
echo "the reason is in /var/cache/caelestia-greeter/greeter.log."
