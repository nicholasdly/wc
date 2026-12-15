#!/usr/bin/env bash
# Runs bin/wc against known inputs and compares the output.
#
# Usage: bash test.sh            (tests ./bin/wc)
#        WC=path/to/wc bash test.sh

set -u
WC=${WC:-$PWD/bin/wc}

pass=0
fail=0

# check NAME EXPECTED ACTUAL
check() {
    if [ "$2" == "$3" ]; then
        pass=$((pass+1))
    else
        fail=$((fail+1))
        printf 'FAIL: %s\n  expected: [%s]\n  actual:   [%s]\n' "$1" "$2" "$3"
    fi
}

# fmt N... — the counts as wc prints them, e.g. "       1       2"
fmt() {
    printf ' %7d' "$@"
}

# feed TEXT [ARGS...] — pipe TEXT (escapes like \n expanded) into wc.
feed() {
    printf '%b' "$1" | "$WC" "${@:2}"
}

# run ARGS... — run wc, setting $out, $err and $status ("ok" or "error").
# Redirect stdin on the call, e.g. `run -l < file`.
run() {
    out=$("$WC" "$@" 2>"$tmp/stderr") && status=ok || status=error
    err=$(cat "$tmp/stderr")
}

# Scratch directory for test files, removed when the script exits.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

printf 'a b\n'    > "$tmp/a"      # 1 line, 2 words, 4 bytes
printf 'c\n'      > "$tmp/b"      # 1 line, 1 word,  2 bytes
printf 'a b\nc\n' > "$tmp/ab"     # 2 lines, 3 words, 6 bytes
printf 'x y z\n'  > "$tmp/-x"     # 1 line, 3 words, 6 bytes (name looks like an option)
: > "$tmp/empty"                  # 0 lines, 0 words, 0 bytes

two_files=$(fmt 1 2 4)" $tmp/a"$'\n'$(fmt 1 1 2)" $tmp/b"$'\n'$(fmt 2 3 6)" total"

# --- stdin ---------------------------------------------------------------
check "empty input"     "$(fmt 0 0 0)"  "$(feed '')"
check "simple line"     "$(fmt 1 2 12)" "$(feed 'hello world\n')"
check "no trailing nl"  "$(fmt 0 2 11)" "$(feed 'hello world')"
check "extra spaces"    "$(fmt 1 2 16)" "$(feed '  hello   world\n')"
check "tabs + newlines" "$(fmt 3 3 7)"  "$(feed 'a\tb\n\nc\n')"
check "only newlines"   "$(fmt 3 0 3)"  "$(feed '\n\n\n')"
check "only spaces"     "$(fmt 0 0 5)"  "$(feed '     ')"
check "single word"     "$(fmt 0 1 4)"  "$(feed 'word')"
check "CRLF endings"    "$(fmt 2 2 6)"  "$(feed 'a\r\nb\r\n')"
check "vtab + formfeed" "$(fmt 0 3 5)"  "$(feed 'a\vb\fc')"
check "UTF-8 bytes"     "$(fmt 1 2 14)" "$(feed 'héllo wörld\n')"
check "punctuation"     "$(fmt 1 1 9)"  "$(feed 'a,b.c!d?\n')"

# --- options -------------------------------------------------------------
check "-l"                    "$(fmt 2)"     "$(feed 'a b\nc\n' -l)"
check "-w"                    "$(fmt 3)"     "$(feed 'a b\nc\n' -w)"
check "-c"                    "$(fmt 6)"     "$(feed 'a b\nc\n' -c)"
check "-lw"                   "$(fmt 2 3)"   "$(feed 'a b\nc\n' -lw)"
check "-cl keeps l,w,c order" "$(fmt 2 6)"   "$(feed 'a b\nc\n' -cl)"
check "separate -l -w"        "$(fmt 2 3)"   "$(feed 'a b\nc\n' -l -w)"
check "-lwc same as default"  "$(fmt 2 3 6)" "$(feed 'a b\nc\n' -lwc)"
check "repeated -ll"          "$(fmt 2)"     "$(feed 'a b\nc\n' -ll)"

run -x < "$tmp/ab"
check "unknown option: fails"            error "$status"
check "unknown option: nothing counted"  ""    "$out"
check "unknown option: named on stderr"  yes   "$([[ $err == *x* ]] && echo yes)"

run -lx < "$tmp/ab"
check "unknown option after valid one: fails" error "$status"

# --- files ---------------------------------------------------------------
for f in README.md LICENSE main.c; do
    check "file $f" "$(wc "$f" | awk '{print $1, $2, $3}')" \
                    "$("$WC" "$f" | awk '{print $1, $2, $3}')"
done

check "file name in output"       "$(fmt 1 2 4) $tmp/a"     "$("$WC" "$tmp/a")"
check "empty file"                "$(fmt 0 0 0) $tmp/empty" "$("$WC" "$tmp/empty")"
check "file with -w"              "$(fmt 2) $tmp/a"         "$("$WC" -w "$tmp/a")"
check "two files + total"         "$two_files"              "$("$WC" "$tmp/a" "$tmp/b")"
check "two files + total with -l" \
    "$(fmt 1) $tmp/a"$'\n'"$(fmt 1) $tmp/b"$'\n'"$(fmt 2) total" \
    "$("$WC" -l "$tmp/a" "$tmp/b")"
check "same file twice" \
    "$(fmt 1 2 4) $tmp/a"$'\n'"$(fmt 1 2 4) $tmp/a"$'\n'"$(fmt 2 4 8) total" \
    "$("$WC" "$tmp/a" "$tmp/a")"
check "file args ignore stdin"    "$(fmt 1 1 2) $tmp/b"     "$(feed 'x y z\n' "$tmp/b")"

# --- "-" and "--" ----------------------------------------------------------
# POSIX utility guidelines: "--" ends options, and "-" as a file means stdin.
# (macOS's own wc doesn't support "-", so only our counts are checked.)

run - < "$tmp/ab"
check "lone - reads stdin: succeeds" ok            "$status"
check "lone - reads stdin: counts"   "$(fmt 2 3 6)" "$(awk '{printf " %7d %7d %7d", $1, $2, $3}' <<< "$out")"

run "$tmp/a" - < "$tmp/b"
check "- among files: succeeds"      ok     "$status"
check "- among files: total"         "2 3 6 total" "$(tail -n 1 <<< "$out" | awk '{print $1, $2, $3, $4}')"

run -- "$tmp/a" "$tmp/b"
check "-- before files: succeeds"    ok          "$status"
check "-- before files: output"      "$two_files" "$out"

run -l -- "$tmp/ab"
check "-- after options: output"     "$(fmt 2) $tmp/ab" "$out"

run -- "$tmp/-x"
check "-- allows dash-named file"    "$(fmt 1 3 6) $tmp/-x" "$out"

run - < /dev/null
check "- is not an illegal option"   no "$([[ $err == *illegal* ]] && echo yes || echo no)"

# --- errors and exit status ------------------------------------------------
run < "$tmp/a"
check "stdin exits 0"      ok "$status"
run "$tmp/a"
check "valid file exits 0" ok "$status"

run does-not-exist
check "missing file: fails"            error "$status"
check "missing file: named on stderr"  yes   "$([[ $err == *does-not-exist* ]] && echo yes)"
check "missing file: nothing on stdout" ""   "$out"

run "$tmp/a" does-not-exist "$tmp/b"
check "missing among good files: others counted" "$two_files" "$out"
check "missing among good files: fails"          error        "$status"

run "$tmp"
check "directory argument: fails" error "$status"

# Reading a directory on stdin fails with EISDIR.
run < "$tmp"
check "stdin read error: fails"              error "$status"
check "stdin read error: no count line"      ""    "$out"
check "stdin read error: says stdin"         yes   "$([[ $err == *stdin* ]] && echo yes)"
check "stdin read error: no (null) in error" no    "$([[ $err == *'(null)'* ]] && echo yes || echo no)"

# /dev/full only exists on Linux; every write to it fails with ENOSPC.
if [ -w /dev/full ]; then
    "$WC" "$tmp/a" > /dev/full 2>/dev/null && status=ok || status=error
    check "stdout write error: fails" error "$status"
fi

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
