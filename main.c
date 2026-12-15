#include <ctype.h>
#include <errno.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned long long uint64;

void count(FILE* fp, uint64* lines, uint64* words, uint64* bytes) {
    int ch;
    bool word = false;

    *lines = 0;
    *words = 0;
    *bytes = 0;

    while ((ch = fgetc(fp)) != EOF) {
        if (ch == '\n') (*lines)++;

        if (isspace(ch)) {
            word = false;
        } else if (!word) {
            word = true;
            (*words)++;
        }

        (*bytes)++;
    }
}

void display(const uint64* lines, const uint64* words, const uint64* bytes, const char* suffix) {
    if (suffix == NULL) {
        printf(" %7llu %7llu %7llu\n", *lines, *words, *bytes);
    } else {
        printf(" %7llu %7llu %7llu %s\n", *lines, *words, *bytes, suffix);
    }
}

int main(int argc, char* argv[]) {
    FILE* fp = stdin;
    uint64 lines, words, bytes;

    if (argc == 1) {
        count(fp, &lines, &words, &bytes);
        display(&lines, &words, &bytes, NULL);
        return 0;
    }

    if (argc == 2) {
        fp = fopen(argv[1], "r");
        if (fp == NULL) {
            fprintf(stderr, "%s: %s: open: %s\n", argv[0], argv[1], strerror(errno));
            exit(1);
        }

        count(fp, &lines, &words, &bytes);
        if (errno == EISDIR) {
            fprintf(stderr, "%s: %s: read: %s\n", argv[0], argv[1], strerror(errno));
            exit(1);
        }

        display(&lines, &words, &bytes, argv[1]);
        fclose(fp);
        return 0;
    }

    uint64 line_total = 0;
    uint64 word_total = 0;
    uint64 byte_total = 0;

    for (int i = 1; i < argc; i++) {
        fp = fopen(argv[i], "r");
        if (fp == NULL) {
            fprintf(stderr, "%s: %s: open: %s\n", argv[0], argv[i], strerror(errno));
            continue;
        }

        count(fp, &lines, &words, &bytes);
        if (errno == EISDIR) {
            fprintf(stderr, "%s: %s: read: %s\n", argv[0], argv[i], strerror(errno));
            continue;
        }

        display(&lines, &words, &bytes, argv[i]);
        fclose(fp);

        line_total += lines;
        word_total += words;
        byte_total += bytes;
    }

    display(&line_total, &word_total, &byte_total, "total");
    return 0;
}
