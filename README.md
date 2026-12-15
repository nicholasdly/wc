# wc

A basic clone of `wc` written in C.

After compiling `main.c`, use the executable to count the number of lines, words, and bytes from standard input (`stdin`).

```bash
# Compile the program.
cc main.c -o bin/wc

# You can pipe text directly into the executable...
echo "Hello, my name is Nick.\nWhat's your name?" | ./bin/wc

# ...or use input redirection.
./bin/wc < README.md
```
