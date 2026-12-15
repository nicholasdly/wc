# wc

A basic clone of `wc` written in C, created as a learning exercise.

After compiling `main.c`, use the executable to count the number of lines, words, and bytes from standard input (`stdin`) or a file.

```bash
# Compile the program.
cc main.c -o bin/wc

# You can provide a file...
./bin/wc README.md

# ...or use input redirection...
./bin/wc < README.md

# ...or pipe text directly into the executable.
echo "Hello, world.\nGoodbye, world." | ./bin/wc
```
