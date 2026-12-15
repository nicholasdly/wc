#!/usr/bin/env bash
# Compares the speed of bin/wc with the system wc. Run with: bash bench.sh
# To compare a different program: WC=path/to/wc bash bench.sh
# To change how many times each program runs: RUNS=10 bash bench.sh

WC=${WC:-./bin/wc}
SYSTEM_WC=$(command -v wc)   # the full path of the system wc, e.g. /usr/bin/wc
RUNS=${RUNS:-5}

if [ ! -x "$WC" ]; then
    echo "Can't find $WC. Build it first with: cc -Wall -Wextra main.c -o bin/wc"
    exit 1
fi

# Make a big test file in a temporary folder, and delete the folder when
# the script ends (even if it is stopped early with Ctrl-C).
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT

# Start with a few lines of text, then double the file again and again
# until it is big enough: 2 copies, 4, 8, ... 2^20 copies.
file="$dir/big.txt"
printf 'The quick brown fox jumps over the lazy dog.\n'   > "$file"
printf '  Tabs\tand   extra   spaces count as gaps too.\n' >> "$file"
printf 'short\n\nlines\n'                                   >> "$file"
for i in $(seq 1 20); do
    cat "$file" "$file" > "$dir/tmp.txt"
    mv "$dir/tmp.txt" "$file"
done

echo "Test file: $(du -h "$file" | cut -f1) ($(wc -l < "$file" | tr -d ' ') lines)"
echo "Each program runs $RUNS times."
echo

# Both programs should agree before we bother timing them.
# (tr squeezes the spaces, because the two may pad their output differently.)
ours=$("$WC" < "$file" | tr -s ' ')
theirs=$("$SYSTEM_WC" < "$file" | tr -s ' ')
if [ "$ours" != "$theirs" ]; then
    echo "Warning: the outputs are different!"
    echo "  $WC: [$ours]"
    echo "  $SYSTEM_WC: [$theirs]"
    echo
fi

# Bash's built-in `time` prints how long a command took. TIMEFORMAT tells it
# to print only the real (wall clock) time in seconds, with 3 decimals.
TIMEFORMAT=%3R

# bench PROGRAM [OPTION]
# Runs PROGRAM on the test file RUNS times and prints the fastest time.
# We keep the fastest because slower runs are usually slowed down by
# something else on the computer, not by the program itself.
bench() {
    best=""
    for i in $(seq 1 "$RUNS"); do
        # Send the program's output to /dev/null (we only want the time),
        # and send what `time` prints (on stderr) into the variable.
        t=$( { time "$@" "$file" > /dev/null; } 2>&1 )
        # bc does decimal maths; it prints 1 if the new time is smaller.
        if [ -z "$best" ] || [ "$(echo "$t < $best" | bc)" -eq 1 ]; then
            best=$t
        fi
    done
    echo "$best"
}

printf '%-10s %12s %12s\n' "options" "system wc" "bin/wc"
printf '%-10s %12s %12s\n' "-------" "---------" "------"
for opt in "" "-l" "-w" "-c"; do
    # $opt has no quotes here, so an empty option disappears instead of
    # being passed as an empty "" argument.
    sys_time=$(bench "$SYSTEM_WC" $opt)
    our_time=$(bench "$WC" $opt)
    printf '%-10s %11ss %11ss\n' "${opt:-(none)}" "$sys_time" "$our_time"
done
