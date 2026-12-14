# caelestia-greeter

A [greetd](https://sr.ht/~kennylevinsen/greetd/) login screen that looks like the
[Caelestia](https://github.com/caelestia-dots/shell) lock screen: clock, date, avatar and
password field on your blurred wallpaper, in your current colour scheme.

<p align="center"><img src="docs/screenshot.jpg" alt="Greeter screenshot" width="480"></p>

It runs Quickshell inside a minimal Hyprland session. The greeter reuses Caelestia's own
lock-screen widgets from the installed `caelestia-shell` package, swapping PAM for greetd.

## Requirements

- Arch Linux with `caelestia-shell` 2.6 or newer, `quickshell` and Hyprland (Lua config, `start-hyprland`)
- `greetd` (installed by the installer)

## Install

```sh
git clone https://github.com/D3m0nZOnFire/caelestia-greeter && cd caelestia-greeter
sudo ./install.sh
systemctl --user enable --now caelestia-greeter-sync.path
systemctl --user start caelestia-greeter-sync.service
sudo systemctl disable sddm && sudo systemctl enable greetd   # or whatever DM you use
```

Reboot. Re-run `sudo ./install.sh` after a `caelestia-shell` update to pick up upstream changes.

### What the installer changes on your system

`install.sh` runs as root. It:

- installs `greetd` (`pacman -S --needed --noconfirm greetd`)
- **replaces `/etc/pam.d/greetd`** (adds gnome-keyring unlock); the original is saved as `/etc/pam.d/greetd.orig`
- **replaces `/etc/greetd/config.toml`**; the original is saved as `/etc/greetd/config.toml.orig`
- writes `/etc/caelestia-greeter/` (a copy of the installed Caelestia shell plus this overlay), replacing it on reinstall but keeping your `local.lua`
- installs the theme-sync user units into `/etc/systemd/user/`
- creates `/var/lib/caelestia-greeter-sync` (owned by you) and `/var/cache/caelestia-greeter`
- adds the `greeter` user to the `video` and `input` groups

It does not switch display managers for you, and it does not touch your own Hyprland or
Caelestia config. The `.orig` backups are only made on the first install, so later runs
don't overwrite them.

### Going back

From a TTY (Ctrl+Alt+F2): `sudo systemctl disable greetd && sudo systemctl enable sddm`.

To restore the original greetd files as well:

```sh
sudo mv /etc/pam.d/greetd.orig /etc/pam.d/greetd
sudo mv /etc/greetd/config.toml.orig /etc/greetd/config.toml
```

## How it works

| File | Purpose |
| --- | --- |
| `shell.qml`, `modules/greeter/` | Greeter UI. `GreetAuth.qml` mimics Caelestia's `Pam.qml` so the lock widgets work unchanged; without greetd it falls back to a PAM check so you can preview it. |
| `hyprland.lua`, `local.lua.example` | Minimal Hyprland config for the greeter session; machine settings come from `local.lua`. Exits the compositor when the greeter quits. |
| `sync.sh`, `systemd/` | User path unit that mirrors your scheme, wallpaper, Caelestia config and `~/.face` to `/var/lib/caelestia-greeter-sync`, which the greeter uses as `HOME`. |
| `greetd/config.toml` | greetd config. Gives Hyprland writable cache/state dirs, since the `greeter` user's home is `/`. |
| `install.sh` | Builds `/etc/caelestia-greeter` from the installed Caelestia shell plus this overlay; installs greetd config and PAM (with gnome-keyring unlock). |

## Configuration

Machine-specific settings go in `/etc/caelestia-greeter/local.lua` (see
[`local.lua.example`](local.lua.example)). The installer creates it on first install with
your username, and keeps it on reinstall. To keep it in your checkout instead, put a
`local.lua` next to `install.sh` (it is git-ignored) and the installer will use that.

- Monitors: copy the `hl.monitor` blocks from your Hyprland config.
- `CAELESTIA_GREETER_USER`: user preselected until someone has logged in (after that, the last user is remembered).
- `CAELESTIA_GREETER_MONITOR`: monitor that shows the login card (others show the wallpaper).
  Falls back to the first screen if it isn't connected.
- `CAELESTIA_GREETER_SESSION`: fallback session command (default `start-hyprland`), used when no
  session files are found. It also preselects the session whose `Exec` starts with the same
  command, until you have logged in once (after that, the last session is remembered).
- `CAELESTIA_GREETER_SESSIONS_DIR`: colon-separated directories to look for session `.desktop` files
  (default `/usr/local/share/wayland-sessions:/usr/share/wayland-sessions`; earlier ones win).
- `CAELESTIA_GREETER_AVATAR_SHAPE`: avatar shape, a [Material shape](https://m3.material.io/styles/shape/overview) name such as `Cookie9Sided` (default) or `Square`. Give several, comma separated, to pick one at random on each start.

Keyboard layout and other Hyprland options are in `hyprland.lua`.

## Users

All accounts with a UID of 1000 or more and a real login shell are listed. With more than
one, switch with ←/→, the arrows, or by clicking the avatar. The last user to log in is
preselected (stored in `/var/cache/caelestia-greeter/last-user`).

Avatars come from `/var/lib/AccountsService/icons/<user>` (what GNOME/KDE settings write),
falling back to the synced `~/.face` for the user running the theme sync. Everyone sees that
user's colours and wallpaper on the login screen.

## Sessions

Every Wayland session installed on the system is listed (the `*.desktop` files in
`/usr/share/wayland-sessions`, which Hyprland, Sway, KDE Plasma (Wayland) and others install). With
more than one, a small session selector appears under the password field: switch with ↑/↓ or the
arrows next to the name. Each user's last session is remembered and preselected when you switch to
them (stored in `/var/cache/caelestia-greeter/last-session`, one `user<TAB>session` per line).
Entries marked `Hidden` or `NoDisplay` are skipped, and so are entries whose command isn't installed
(a leftover `.desktop` file from a removed package); those are noted in the greeter's log.

The session's `Exec` line is split on whitespace, so entries that rely on shell quoting won't
work. X11 sessions (`/usr/share/xsessions`) are not listed.

## Preview without logging out

```sh
CAELESTIA_GREETER_HOME=/var/lib/caelestia-greeter-sync CAELESTIA_GREETER_CACHE=/tmp/cg-cache \
    start-hyprland -- --config /etc/caelestia-greeter/hyprland.lua
```

Opens the installed greeter in a nested Hyprland window. Without greetd the password is
checked against your own account and the session launch is only logged. Set
`CAELESTIA_GREETER_PASSWD` to a fake passwd file to preview the user switcher, and
`CAELESTIA_GREETER_SESSIONS_DIR` to a folder of fake `.desktop` files to preview the session picker.

## Limitations

- Wayland sessions only (no X11 sessions).
- One theme for the login screen (from the user running the sync).
- No "switch user" while logged in: greetd runs one session at a time.
- No fingerprint / face unlock.

## Credits

All of the visual design and the lock-screen widgets come from
[caelestia-dots/shell](https://github.com/caelestia-dots/shell). This project only adapts
them for greetd. Built on [Quickshell](https://quickshell.org) and [greetd](https://sr.ht/~kennylevinsen/greetd/).

## License

GPL-3.0, as it is derived from Caelestia's shell.
