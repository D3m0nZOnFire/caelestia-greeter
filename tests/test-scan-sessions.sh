#!/bin/sh
# scan-sessions.sh: lists visible sessions, flags missing commands, copes with quoted paths.
. "$(dirname "$0")/lib.sh"
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tab=$(printf '\t')

mkdir -p "$tmp/a" "$tmp/b" "$tmp/with space"
printf '#!/bin/sh\nexit 0\n' > "$tmp/with space/my session"
chmod +x "$tmp/with space/my session"

# desktop DIR FILE NAME EXEC
desktop() { printf '[Desktop Entry]\nName=%s\nExec=%s\n' "$3" "$4" > "$tmp/$1/$2.desktop"; }
desktop a plain "Plain" 'sh'
desktop a args "With Args" 'bash --norc %u'
desktop a quotedsh "Quoted sh -c" 'sh -c "echo hi there"'
desktop a quotedpath "Quoted Path" "\"$tmp/with space/my session\" --flag"
desktop a missing "Missing" 'definitely-not-installed --x'
desktop a missingq "Missing Quoted" '"/nope/not here/prog" arg'
desktop b plain "Dup" 'sh'
printf '[Desktop Entry]\nName=Hidden\nExec=sh\nNoDisplay=true\n' > "$tmp/a/hidden.desktop"
printf '[Desktop Entry]\nName=Localised\nName[de]=Lokal\nExec=sh\n[Desktop Action X]\nName=Action\nExec=nope\n' > "$tmp/a/local.desktop"
printf 'not a desktop file\n' > "$tmp/a/readme.txt"

expected=$(printf '%s\n' \
    "!${tab}T/a/missing.desktop${tab}Missing${tab}definitely-not-installed --x" \
    "!${tab}T/a/missingq.desktop${tab}Missing Quoted${tab}\"/nope/not here/prog\" arg" \
    "T/a/args.desktop${tab}With Args${tab}bash --norc %u" \
    "T/a/local.desktop${tab}Localised${tab}sh" \
    "T/a/plain.desktop${tab}Plain${tab}sh" \
    "T/a/quotedpath.desktop${tab}Quoted Path${tab}\"T/with space/my session\" --flag" \
    "T/a/quotedsh.desktop${tab}Quoted sh -c${tab}sh -c \"echo hi there\"" \
    "T/b/plain.desktop${tab}Dup${tab}sh")

for shell in dash bash sh; do
    command -v "$shell" >/dev/null 2>&1 || continue
    actual=$($shell "$root/scan-sessions.sh" "$tmp/a" "$tmp/b" | sed "s#$tmp#T#g" | LC_ALL=C sort)
    check "output under $shell" "$expected" "$actual"
done

check "missing and empty directories give no output" "" "$(sh "$root/scan-sessions.sh" "$tmp/nope" "$tmp/with space")"

finish
