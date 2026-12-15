#include <ctype.h>
#include <err.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#define BUF_SIZE 65536

typedef struct {
    bool lines;
    bool words;
    bool bytes;
} Options;

typedef struct {
    unsigned long long lines;
    unsigned long long words;
    unsigned long long bytes;
} Counts;

static Counts count(FILE* fp) {
    Counts counts = {0, 0, 0};

    static unsigned char buf[BUF_SIZE];
    size_t n;

    bool in_word = false;

    while ((n = fread(buf, 1, sizeof buf, fp)) > 0) {
        for (size_t i = 0; i < n; i++) {
            unsigned char ch = buf[i];

            if (ch == '\n') counts.lines++;
            if (isspace(ch)) {
                in_word = false;
            } else if (!in_word) {
                in_word = true;
                counts.words++;
            }
        }

        counts.bytes += n;
    }

    return counts;
}

static void display(const Counts* counts, const Options* opts, const char* suffix) {
    if (opts->lines) printf(" %7llu", counts->lines);
    if (opts->words) printf(" %7llu", counts->words);
    if (opts->bytes) printf(" %7llu", counts->bytes);

    // If all options are disabled (default behavior), display all counts.
    if (!opts->lines && !opts->words && !opts->bytes) {
        printf(" %7llu %7llu %7llu", counts->lines, counts->words, counts->bytes);
    }

    if (suffix == NULL) {
        putchar('\n');
    } else {
        printf(" %s\n", suffix);
    }
}

int main(int argc, char* argv[]) {
    int status = 0;

    Options opts = {false, false, false};
    Counts total = {0, 0, 0};

    int opt;
    while ((opt = getopt(argc, argv, "clw")) != -1) {
        switch (opt) {
            case 'c':
                opts.bytes = true;
                break;
            case 'l':
                opts.lines = true;
                break;
            case 'w':
                opts.words = true;
                break;
            case '?':
            default:
                fprintf(stderr, "usage: wc [-clw] [file ...]\n");
                exit(1);
        }
    }

    // From here on, `argv` holds only the file operands.
    argc -= optind;
    argv += optind;

    if (argc == 0) {
        Counts counts = count(stdin);
        if (ferror(stdin)) err(1, "stdin: read");
        display(&counts, &opts, NULL);
    }

    for (int f = 0; f < argc; f++) {
        FILE* fp = fopen(argv[f], "r");
        if (fp == NULL) {
            warn("%s: open", argv[f]);
            status = 1;
            continue;
        }

        Counts counts = count(fp);
        bool failed = ferror(fp);
        fclose(fp);

        if (failed) {
            warn("%s: read", argv[f]);
            status = 1;
            continue;
        }

        display(&counts, &opts, argv[f]);

        total.lines += counts.lines;
        total.words += counts.words;
        total.bytes += counts.bytes;
    }

    if (argc > 1) display(&total, &opts, "total");
    if (fflush(stdout) != 0 || ferror(stdout)) err(1, "stdout: write");

    return status;
}
