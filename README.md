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
git clone https://github.com/Twee4/caelestia-greeter && cd caelestia-greeter
sudo ./install.sh
systemctl --user enable --now caelestia-greeter-sync.path
systemctl --user start caelestia-greeter-sync.service
./smoke-test.sh                                               # optional: does the greeter load?
sudo systemctl disable sddm && sudo systemctl enable greetd   # or whatever DM you use
```

Reboot. Re-run `sudo ./install.sh` after a `caelestia-shell` update to pick up upstream changes.
The greeter borrows internals of `caelestia-shell`, which can change between releases: the installer
checks for that first (see below), and if the greeter ever fails to start you get a text login
instead of a blank screen.

### What the installer changes on your system

`install.sh` runs as root. It:

- first runs `check-compat.sh` on the installed `caelestia-shell` (version, the files and the `Pam`
  members the greeter relies on) and **stops without changing anything** if they are missing; set
  `CAELESTIA_GREETER_FORCE=1` to install anyway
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
| `greetd/config.toml`, `greetd/greeter-session.sh` | greetd config, which runs the wrapper script. The wrapper gives Hyprland writable cache/state dirs (the `greeter` user's home is `/`), starts the greeter, and falls back to a text login (`agreety`) if nobody got logged in. |
| `scan-sessions.sh` | Lists the Wayland sessions for the session picker. |
| `install.sh`, `check-compat.sh` | Builds `/etc/caelestia-greeter` from the installed Caelestia shell plus this overlay; installs greetd config and PAM (with gnome-keyring unlock). `check-compat.sh` runs first and refuses an incompatible `caelestia-shell`. |
| `smoke-test.sh` | Loads the installed greeter for a few seconds in your current Wayland session and reports whether it loads. |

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
- `CAELESTIA_GREETER_POWER`: set to `0` to hide the power buttons (see [Power buttons](#power-buttons)).
- `CAELESTIA_GREETER_AVATAR_SHAPE`: avatar shape, a [Material shape](https://m3.material.io/styles/shape/overview) name such as `Cookie9Sided` (default) or `Square`. Give several, comma separated, to pick one at random on each start.

## Keyboard layout

The login screen uses the `us` layout unless `/etc/caelestia-greeter/local.lua` says otherwise:

```lua
greeter_keyboard = { layout = "us,my", variant = "", options = "grp:alt_shift_toggle" }
```

`layout`, `variant` and `options` are the same as `kb_layout`, `kb_variant` and `kb_options` in
Hyprland. With more than one layout, the current one is shown in the bottom-left corner (click it
to switch to the next one; `options` can add a shortcut such as Alt+Shift). With a single layout
the indicator is hidden. Caelestia's own message about Caps Lock / Num Lock / a non-default layout
is shown above the password field as on the lock screen.

Other Hyprland options are in `hyprland.lua`. Num Lock is on by default (`numlock_by_default`);
set it to `false` there if you don't want that.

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
more than one, a small session selector appears under the password field: switch with ↑/↓, the
arrows next to the name, or the mouse wheel anywhere on screen (hover over the pill for a reminder). Each user's last session is remembered and preselected when you switch to
them (stored in `/var/cache/caelestia-greeter/last-session`, one `user<TAB>session` per line).
Entries marked `Hidden` or `NoDisplay` are skipped, and so are entries whose command isn't installed
(a leftover `.desktop` file from a removed package); those are noted in the greeter's log.

The session's `Exec` line is split the way the Desktop Entry spec describes: double quotes group
words (`sh -c "echo hi"`, `"/path with spaces/session"`) and field codes such as `%u` are dropped.
Anything beyond that, like environment-variable assignments or pipes, needs an `env` or `sh -c`
wrapper. X11 sessions (`/usr/share/xsessions`) are not listed.

## Session output

The chosen session is started through `session-launch.sh`, which sends its console output to
`~/.cache/caelestia-greeter-session.log` (replaced at every login) instead of the screen. Without
that, Hyprland prints its ASCII logo and start-up lines on the text console between the login screen
and your desktop. If a session fails to start, look in that log.

## Power buttons

Power off, restart and sleep buttons sit in the bottom-right corner of the main screen. Each needs
a second click within three seconds ("Click again to power off"), so a stray click can't switch
the machine off. They run `systemctl poweroff`, `reboot` or `suspend` as the `greeter` user, which
logind normally allows for the active local session. If your system refuses (for example while
another user is still logged in on a different seat or VT), the button shows "Not allowed to ..."
and nothing happens; a polkit rule can grant it, for example in
`/etc/polkit-1/rules.d/50-caelestia-greeter-power.rules`:

```js
polkit.addRule(function(action, subject) {
    if (subject.user == "greeter" &&
        /^org\.freedesktop\.login1\.(power-off|reboot|suspend)(-multiple-sessions)?$/.test(action.id)) {
        return polkit.Result.YES;
    }
});
```

That rule is a system security change, so the installer does not add it for you. In the preview
(without greetd) the buttons only log what they would do. Set `CAELESTIA_GREETER_POWER=0` to hide them.

## If the greeter fails to start

greetd runs `/etc/caelestia-greeter/greeter-session.sh`. If the graphical greeter quits without
anyone logging in (for example after a `caelestia-shell` update it no longer matches), the script
falls back to a plain text login, so you can still get in. The greeter's own output, including the
error, is kept in `/var/cache/caelestia-greeter/greeter.log`. After updating `caelestia-shell`,
re-run `sudo ./install.sh`: if the update broke something the greeter needs, the installer says
what and leaves the working install alone.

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

## Keeping up with caelestia-shell updates

The greeter is built from your installed caelestia-shell, so after an update it has to be
rebuilt. Either re-run `sudo ./install.sh`, or install a pacman hook once and forget about it:

```sh
sudo ./install.sh --pacman-hook
```

After every install or upgrade of `caelestia-shell`, the hook runs
`/etc/caelestia-greeter/refresh.sh` as root. It rebuilds the greeter from the new version and
keeps your `local.lua`. If the new caelestia-shell no longer has what the greeter needs, it
changes nothing and prints why, so a working login screen is never replaced by a broken one.
Remove the hook with `sudo rm /etc/pacman.d/hooks/caelestia-greeter.hook`.

The hook is opt-in because it runs a script as root during package updates; the script lives
in `/etc/caelestia-greeter`, which only root can write to.

## Development

The scripts and the Exec-line parser have tests that run without Quickshell, greetd or a
Wayland session (they use fakes for `qs`, `pacman`, `agreety` and `start-hyprland`):

```sh
sh tests/run.sh
```

The same tests run on every push through GitHub Actions. The QML itself can only be checked
by running it: use `./smoke-test.sh` after installing.

## Credits

All of the visual design and the lock-screen widgets come from
[caelestia-dots/shell](https://github.com/caelestia-dots/shell). This project only adapts
them for greetd. Built on [Quickshell](https://quickshell.org) and [greetd](https://sr.ht/~kennylevinsen/greetd/).

## License

GPL-3.0, as it is derived from Caelestia's shell.
