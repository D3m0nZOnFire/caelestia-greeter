#!/bin/sh
# Lists the Wayland sessions found in the given directories, one tab-separated line each:
#   <file>  <Name>  <Exec>        a session that can be started
#   !  <file>  <Name>  <Exec>     a visible entry whose command isn't installed
# Entries marked Hidden or NoDisplay are left out. Run by GreetAuth.qml; the Exec line is
# split into arguments there.
#
# Usage: scan-sessions.sh DIR [DIR...]

tab=$(printf '\t')

for d in "$@"; do
    for f in "$d"/*.desktop; do
        [ -f "$f" ] || continue
        awk '
            /^\[/ { sec = $0; next }
            sec != "[Desktop Entry]" { next }
            /^Name=/ && n == "" { n = substr($0, 6) }
            /^Exec=/ && e == "" { e = substr($0, 6) }
            /^(Hidden|NoDisplay)=true/ { h = 1 }
            END { if (n != "" && e != "" && !h) printf "%s\t%s\t%s\n", FILENAME, n, e }
        ' "$f" | while IFS="$tab" read -r file name cmd; do
            # First word of Exec, which may be a quoted path containing spaces
            case $cmd in
                \"*) first=${cmd#\"}; first=${first%%\"*} ;;
                *)   first=${cmd%% *}; first=${first%%"$tab"*} ;;
            esac
            if command -v "$first" >/dev/null 2>&1; then
                printf '%s\t%s\t%s\n' "$file" "$name" "$cmd"
            else
                printf '!\t%s\t%s\t%s\n' "$file" "$name" "$cmd"
            fi
        done
    done
done
