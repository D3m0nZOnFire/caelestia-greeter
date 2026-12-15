#!/bin/sh
# check-compat.sh: accepts a caelestia-shell that has what the greeter needs, refuses the rest.
# pacman and vercmp are fakes so the result does not depend on what is installed here.
. "$(dirname "$0")/lib.sh"
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin"
# Fake pacman: reports the version in $FAKE_VERSION, or "not installed" when it is empty
cat > "$tmp/bin/pacman" <<'EOF'
#!/bin/sh
[ -n "$FAKE_VERSION" ] || exit 1
echo "caelestia-shell $FAKE_VERSION"
EOF
# Fake vercmp: compares dotted versions, ignoring a -pkgrel suffix
cat > "$tmp/bin/vercmp" <<'EOF'
#!/bin/sh
a=${1%%-*}
b=${2%%-*}
if [ "$a" = "$b" ]; then echo 0; exit 0; fi
first=$(printf '%s\n%s\n' "$a" "$b" | sort -V | head -n 1)
if [ "$first" = "$a" ]; then echo -1; else echo 1; fi
EOF
chmod +x "$tmp/bin/pacman" "$tmp/bin/vercmp"

# tree NAME: a fake caelestia-shell directory with everything the greeter needs
tree() {
    d=$tmp/$1
    mkdir -p "$d/assets/google-sans-flex" "$d/assets/pam.d" "$d/modules/lock/center"
    : > "$d/assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf"
    printf 'Scope {\n    readonly property alias passwd: passwd\n    readonly property alias fprint: fprint\n    readonly property alias face: face\n}\n' > "$d/modules/lock/Pam.qml"
    for f in PasswordInput InputField StateMessage; do : > "$d/modules/lock/center/$f.qml"; done
}

# compat TREE [VERSION]: prints "exit=N" followed by what it said
compat() {
    FAKE_VERSION=${2:-} PATH="$tmp/bin:$PATH" sh "$root/check-compat.sh" "$tmp/$1" 2>&1
    echo "exit=$?"
}

tree good
out=$(compat good 2.6.0-1)
check_contains "a complete tree is accepted" "looks compatible" "$out"
check_contains "and exits 0" "exit=0" "$out"

check_contains "a newer version is accepted" "exit=0" "$(compat good 2.7.1-2)"
check_contains "without pacman the version is not checked" "exit=0" "$(compat good)"

out=$(compat good 2.5.9-1)
check_contains "an older caelestia-shell is refused" "older than 2.6.0" "$out"
check_contains "with exit 1" "exit=1" "$out"

tree nofont
rm "$tmp/nofont"/assets/google-sans-flex/*.ttf
check_contains "a missing font is refused" "GoogleSansFlex" "$(compat nofont 2.6.0-1)"

tree oldpam
sed -i '/alias face/d' "$tmp/oldpam/modules/lock/Pam.qml"
out=$(compat oldpam 2.6.0-1)
check_contains "a Pam object without 'face' is refused" "no 'face'" "$out"
check_contains "with exit 1" "exit=1" "$out"

tree nowidget
rm "$tmp/nowidget/modules/lock/center/StateMessage.qml"
check_contains "a missing lock widget is refused" "StateMessage.qml is missing" "$(compat nowidget 2.6.0-1)"

check_contains "a missing directory is refused" "exit=1" "$(compat does-not-exist 2.6.0-1)"

finish
