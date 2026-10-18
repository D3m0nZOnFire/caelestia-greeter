# Security policy

## Reporting a vulnerability

Please report vulnerabilities privately through GitHub:
**[Report a vulnerability](https://github.com/D3m0nZOnFire/caelestia-greeter/security/advisories/new)**
(repository → Security → Report a vulnerability).

Don't open a public issue or pull request for a security problem until a fix is released.

Include what you found, how to reproduce it, the version or commit you tested, and the impact you expect.
You'll get a reply as soon as possible. Once a fix is released, you'll be credited in the advisory unless you'd rather not be.

## Supported versions

Only the latest commit on `main` gets security fixes. Update with `git pull && sudo ./install.sh`.

## Scope

In scope: the greeter, `install.sh` (it runs as root), the PAM file it installs to `/etc/pam.d/greetd`, the greetd
config, and the theme-sync units. Anything that lets someone log in without the right password, or read another user's
data from the login screen, is especially welcome.

Out of scope: bugs in greetd, Quickshell, Hyprland or Caelestia themselves. Report those upstream.
