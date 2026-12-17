#!/bin/sh
# Install the Caelestia greetd greeter. Run with sudo from this directory.
# Does NOT switch display managers; that is done separately (see end of output).
set -eu

pacman_hook=0
for arg in "$@"; do
    case $arg in
        --pacman-hook) pacman_hook=1 ;;
        *) echo "usage: sudo ./install.sh [--pacman-hook]" >&2; exit 1 ;;
    esac
done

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

# Stage our files laid out like the installed greeter, then build from them
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -r "$src/modules" "$stage/modules"
install -m 644 "$src/shell.qml" "$src/hyprland.lua" "$stage/"
install -m 755 "$src/sync.sh" "$src/scan-sessions.sh" "$src/check-compat.sh" \
    "$src/build-greeter.sh" "$src/refresh.sh" "$src/session-launch.sh" "$src/greetd/greeter-session.sh" "$stage/"
# Machine-specific settings: ./local.lua wins, then the previous install's, then the example
if [ -f "$src/local.lua" ]; then
    install -m 644 "$src/local.lua" "$stage/local.lua"
elif [ -f "$dst/local.lua" ]; then
    install -m 644 "$dst/local.lua" "$stage/local.lua"
else
    sed "s/@USER@/$owner/" "$src/local.lua.example" > "$stage/local.lua"
fi
sh "$src/build-greeter.sh" "$base" "$stage" "$dst"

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

if [ "$pacman_hook" = 1 ]; then
    install -d /etc/pacman.d/hooks
    install -m 644 "$src/pacman/caelestia-greeter.hook" /etc/pacman.d/hooks/caelestia-greeter.hook
    echo "Installed the pacman hook: the greeter is rebuilt after each caelestia-shell update."
fi

echo
echo "Enable the theme sync as your user (once):"
echo "  systemctl --user enable --now caelestia-greeter-sync.path && systemctl --user start caelestia-greeter-sync.service"
echo "Installed. To switch from SDDM to greetd (takes effect on reboot):"
echo "  sudo systemctl disable sddm && sudo systemctl enable greetd"
echo "To go back from a TTY (Ctrl+Alt+F2):"
echo "  sudo systemctl disable greetd && sudo systemctl enable sddm"
if [ "$pacman_hook" = 0 ]; then
    echo "Optional: keep the greeter in step with caelestia-shell updates (a pacman hook, run as root):"
    echo "  sudo ./install.sh --pacman-hook"
fi
echo "Optional: check that the greeter loads, as your normal user in a Wayland session:"
echo "  $src/smoke-test.sh"
echo "If the graphical greeter ever fails to start, greetd falls back to a text login;"
echo "the reason is in /var/cache/caelestia-greeter/greeter.log."
