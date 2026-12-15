# wc

A small clone of the Unix `wc` utility, written in C as a learning exercise. It counts the lines, words, and bytes in files or standard input.

```
usage: wc [-clw] [file ...]
```

## Building

The program is a single C file with no dependencies beyond the standard library and POSIX.

```bash
mkdir -p bin
cc -Wall -Wextra main.c -o bin/wc
```

## Usage

Pass one or more files, or pipe text to standard input:

```bash
./bin/wc README.md
./bin/wc README.md LICENSE main.c
./bin/wc < README.md
printf 'Hello, world.\nGoodbye, world.' | ./bin/wc
```

With no options, `wc` prints the line, word and byte counts. With more than one file, it adds a `total` line:

```
$ ./bin/wc README.md LICENSE
      81     434    2540 README.md
      21     169    1068 LICENSE
     102     603    3608 total
```

### Options

| Option | Prints           |
| ------ | ---------------- |
| `-l`   | the line count   |
| `-w`   | the word count   |
| `-c`   | the byte count   |

Options can be combined (`-lw`) or given separately (`-l -w`). The counts are always printed in the order lines, words, bytes, whatever order the options are given in. Use `--` to end the options, for example to count a file whose name starts with `-`:

```bash
./bin/wc -l -- -notes.txt
```

### What counts as what

- **Lines** are newline characters (`\n`). A final line with no trailing newline is not counted, as in the system `wc`.
- **Words** are runs of characters separated by whitespace (space, tab, newline, carriage return, vertical tab, form feed).
- **Bytes** are raw bytes, so a multibyte UTF-8 character counts as more than one.

### Exit status

`wc` exits with `0` on success and `1` if any file could not be opened or read. A missing file does not stop the others from being counted: an error is printed to stderr and `wc` moves on to the next file.

## Differences from the system `wc`

- There is no `-m` option (character count) and no locale support; input is treated as bytes.
- `-` is treated as an ordinary file name, not as standard input.
- Options must come before file names on macOS. On Linux, glibc's `getopt` also accepts options after file names.

## Testing

`test.sh` runs the built binary against known inputs and compares its output with the expected counts, including comparisons with the system `wc`:

```bash
bash test.sh                    # tests ./bin/wc
WC=path/to/wc bash test.sh      # tests another binary
```

The tests run on Ubuntu and macOS in GitHub Actions on every push and pull request.

## License

[MIT](LICENSE)
