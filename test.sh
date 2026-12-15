#!/usr/bin/env bash
# Tests bin/wc. Run with: bash test.sh
# To test a different program: WC=path/to/wc bash test.sh

WC=${WC:-./bin/wc}

passed=0
failed=0

# check NAME EXPECTED ACTUAL
check() {
    if [ "$2" == "$3" ]; then
        passed=$((passed + 1))
    else
        failed=$((failed + 1))
        echo "FAIL: $1"
        echo "  expected: [$2]"
        echo "  actual:   [$3]"
    fi
}

# Make some test files in a temporary folder.
dir=$(mktemp -d)
printf 'a b\n'    > "$dir/a"
printf 'c\n'      > "$dir/b"
printf 'a b\nc\n' > "$dir/ab"
printf 'x y z\n'  > "$dir/-x"
printf ''         > "$dir/empty"

# Each count is printed as a space plus 7 characters, padded on the left.
# For example 1 line, 2 words, 12 bytes looks like this:
#   "       1       2      12"


echo "--- standard input"

check "empty input"     "       0       0       0" "$(printf ''                | $WC)"
check "simple line"     "       1       2      12" "$(printf 'hello world\n'   | $WC)"
check "no newline"      "       0       2      11" "$(printf 'hello world'     | $WC)"
check "extra spaces"    "       1       2      16" "$(printf '  hello   world\n' | $WC)"
check "tabs"            "       3       3       7" "$(printf 'a\tb\n\nc\n'     | $WC)"
check "only newlines"   "       3       0       3" "$(printf '\n\n\n'          | $WC)"
check "only spaces"     "       0       0       5" "$(printf '     '           | $WC)"
check "one word"        "       0       1       4" "$(printf 'word'            | $WC)"
check "CRLF endings"    "       2       2       6" "$(printf 'a\r\nb\r\n'      | $WC)"
check "vtab, formfeed"  "       0       3       5" "$(printf 'a\vb\fc'         | $WC)"
check "UTF-8"           "       1       2      14" "$(printf 'héllo wörld\n'   | $WC)"
check "punctuation"     "       1       1       9" "$(printf 'a,b.c!d?\n'      | $WC)"


echo "--- options"

check "-l"            "       2"                 "$($WC -l     < "$dir/ab")"
check "-w"            "       3"                 "$($WC -w     < "$dir/ab")"
check "-c"            "       6"                 "$($WC -c     < "$dir/ab")"
check "-lw"           "       2       3"         "$($WC -lw    < "$dir/ab")"
check "-cl"           "       2       6"         "$($WC -cl    < "$dir/ab")"
check "-l -w"         "       2       3"         "$($WC -l -w  < "$dir/ab")"
check "-lwc"          "       2       3       6" "$($WC -lwc   < "$dir/ab")"
check "-ll"           "       2"                 "$($WC -ll    < "$dir/ab")"

output=$($WC -x < "$dir/ab" 2> "$dir/error")
check "unknown option fails"            1  "$?"
check "unknown option prints no counts" "" "$output"
grep -q "option" "$dir/error"
check "unknown option is explained"     0  "$?"

$WC -lx < "$dir/ab" 2> /dev/null
check "unknown option after -l fails" 1 "$?"


echo "--- files"

# Compare with the system's wc. Only the numbers are compared,
# because the spacing differs between macOS and Linux.
for file in README.md LICENSE main.c; do
    expected=$(wc "$file" | awk '{print $1, $2, $3}')
    actual=$($WC "$file" | awk '{print $1, $2, $3}')
    check "same as system wc: $file" "$expected" "$actual"
done

check "file name"   "       1       2       4 $dir/a"     "$($WC "$dir/a")"
check "empty file"  "       0       0       0 $dir/empty" "$($WC "$dir/empty")"
check "file and -w" "       2 $dir/a"                     "$($WC -w "$dir/a")"
check "ignores standard input when given a file" \
    "       1       1       2 $dir/b" \
    "$(printf 'x y z\n' | $WC "$dir/b")"

two_files="       1       2       4 $dir/a
       1       1       2 $dir/b
       2       3       6 total"

check "two files" "$two_files" "$($WC "$dir/a" "$dir/b")"

check "two files with -l" \
"       1 $dir/a
       1 $dir/b
       2 total" \
    "$($WC -l "$dir/a" "$dir/b")"

check "same file twice" \
"       1       2       4 $dir/a
       1       2       4 $dir/a
       2       4       8 total" \
    "$($WC "$dir/a" "$dir/a")"


echo "--- \"--\" ends the options"

check "-- before files" "$two_files"                    "$($WC -- "$dir/a" "$dir/b")"
check "-- after -l"     "       2 $dir/ab"              "$($WC -l -- "$dir/ab")"
check "file named -x"   "       1       3       6 $dir/-x" "$($WC -- "$dir/-x")"

$WC - < /dev/null 2> "$dir/error"
grep -q "illegal" "$dir/error"
check "- is not an illegal option" 1 "$?"


echo "--- errors"

$WC < "$dir/a" > /dev/null
check "standard input succeeds" 0 "$?"

$WC "$dir/a" > /dev/null
check "file succeeds" 0 "$?"

output=$($WC does-not-exist 2> "$dir/error")
check "missing file fails"            1  "$?"
check "missing file prints no counts" "" "$output"
grep -q "does-not-exist" "$dir/error"
check "missing file is named"         0  "$?"

output=$($WC "$dir/a" does-not-exist "$dir/b" 2> /dev/null)
check "missing file among others fails"          1            "$?"
check "missing file among others: others counted" "$two_files" "$output"

$WC "$dir" > /dev/null 2> /dev/null
check "folder fails" 1 "$?"

# Reading a folder as standard input fails.
output=$($WC < "$dir" 2> "$dir/error")
check "standard input error fails"            1  "$?"
check "standard input error prints no counts" "" "$output"
grep -q "stdin" "$dir/error"
check "standard input error says stdin"       0  "$?"

# /dev/full only exists on Linux. Writing to it always fails.
if [ -e /dev/full ]; then
    $WC "$dir/a" > /dev/full 2> /dev/null
    check "write error fails" 1 "$?"
fi


rm -rf "$dir"

echo
echo "$passed passed, $failed failed"

if [ "$failed" -ne 0 ]; then
    exit 1
fi
