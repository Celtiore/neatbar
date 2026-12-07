cmd_test() {
    if [ "$PLATFORM" = ios ]; then ios_test; return; fi
    local out status=0
    out="$(swift test 2>&1)" || status=$?
    echo "$out" | grep -E "error:|failed|Executed [0-9]+ tests?," | tail -3 || true
    [ "$status" = 0 ] || { echo "$out" | tail -20 >&2; die "tests en échec"; }
}
