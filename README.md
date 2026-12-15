# wc

A basic clone of `wc` written in C, created as a learning exercise.

```
NAME
    wc - word, line, character, and byte count

SYNOPSIS
    wc [-clw] [file ...]
```

After compiling `main.c`, use the executable to count the number of lines, words, and bytes from standard input (`stdin`), a single file, or multiple files.

```bash
# Compile the program.
cc main.c -o bin/wc

# You can provide files to read directly.
./bin/wc README.md
./bin/wc README.md LICENSE main.c

# Or use shell operators.
./bin/wc < README.md
echo "Hello, world.\nGoodbye, world." | ./bin/wc

# You can also use options to specify what counts are displayed:
./bin/wc -l README.md   # Display line count only.
./bin/wc -w README.md   # Display word count only.
./bin/wc -c README.md   # Display byte count only.
./bin/wc -lw README.md  # Display line and word count only.
```
