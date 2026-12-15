#include <ctype.h>
#include <stdio.h>

int main(void) {
    int lines = 0;
    int words = 0;
    int bytes = 0;

    int ch;
    int wl = 0;

    while ((ch = getchar()) != EOF) {
        if (ch == '\n') lines++;

        if (isspace(ch)) {
            wl = 0;
        } else if (wl == 0) {
            words++;
            wl++;
        } else {
            wl++;
        }

        bytes++;
    }

    printf("%8d%8d%8d\n", lines, words, bytes);
    return 0;
}
