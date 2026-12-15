#include <stdbool.h>
#include <ctype.h>
#include <stdio.h>

int main(void) {
    unsigned long long lines = 0;
    unsigned long long words = 0;
    unsigned long long bytes = 0;

    int ch;
    bool word = false;

    while ((ch = getchar()) != EOF) {
        if (ch == '\n') lines++;

        if (isspace(ch)) {
            word = false;
        } else if (!word) {
            words++;
            word = true;
        }

        bytes++;
    }

    printf(" %7llu %7llu %7llu\n", lines, words, bytes);
    return 0;
}
