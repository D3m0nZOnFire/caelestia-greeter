#!/bin/sh
# Runs every test in this folder. Usage: sh tests/run.sh
# Exits non-zero if any test fails. Needs sh, awk, timeout and, for the Exec parser test, node.

cd "$(dirname "$0")/.." || exit 1

failed=0
total=0
for t in tests/test-*.sh tests/test-*.js; do
    [ -e "$t" ] || continue
    total=$((total + 1))
    echo "== $t"
    case $t in
        *.js)
            if command -v node >/dev/null 2>&1; then
                node "$t"
            else
                echo "  skipped: node not installed"
            fi
            ;;
        *) sh "$t" ;;
    esac || {
        failed=$((failed + 1))
        echo "  -> $t FAILED"
    }
done

echo
if [ "$failed" -eq 0 ]; then
    echo "All $total test files passed."
else
    echo "$failed of $total test files failed."
    exit 1
fi
