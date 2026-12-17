# Tiny helpers shared by the shell tests (source this, don't run it).

fails=0

# check LABEL EXPECTED ACTUAL
check() {
    if [ "$2" = "$3" ]; then
        echo "  ok   $1"
    else
        echo "  FAIL $1"
        echo "       expected: $2"
        echo "       actual:   $3"
        fails=$((fails + 1))
    fi
}

# check_contains LABEL NEEDLE HAYSTACK
check_contains() {
    case $3 in
        *"$2"*) echo "  ok   $1" ;;
        *)
            echo "  FAIL $1"
            echo "       expected to contain: $2"
            echo "       actual:              $3"
            fails=$((fails + 1))
            ;;
    esac
}

# Call last: exits non-zero if any check failed
finish() {
    if [ "$fails" -eq 0 ]; then
        exit 0
    fi
    echo "  $fails check(s) failed"
    exit 1
}
