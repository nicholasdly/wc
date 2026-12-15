#include <ctype.h>
#include <errno.h>
#include <stdbool.h>
#include <stdio.h>
#include <string.h>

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

bool is_opt(const char* arg) {
    return arg[0] == '-';
}

void parse(Options* opts, const char* arg) {
    for (size_t i = 0; arg[i] != '\0'; i++) {
        switch (arg[i]) {
            case 'l':
                opts->lines = true;
                break;
            case 'w':
                opts->words = true;
                break;
            case 'c':
                opts->bytes = true;
                break;
        }
    }
}

Counts count(FILE* fp) {
    Counts counts = {0, 0, 0};

    int ch;
    bool in_word = false;

    while ((ch = fgetc(fp)) != EOF) {
        if (ch == '\n') counts.lines++;

        if (isspace(ch)) {
            in_word = false;
        } else if (!in_word) {
            in_word = true;
            counts.words++;
        }

        counts.bytes++;
    }

    return counts;
}

void display(const Counts* counts, const Options* opts, const char* suffix) {
    if (opts->lines) printf(" %7llu", counts->lines);
    if (opts->words) printf(" %7llu", counts->words);
    if (opts->bytes) printf(" %7llu", counts->bytes);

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
    bool had_error = false;
    FILE* fp = stdin;

    Options opts = {false, false, false};
    Counts counts = {0, 0, 0};
    Counts total = {0, 0, 0};

    int i = 1; // The current argument index.
    int offset = 0; // The current argument index, excluding options.

    // Attempt to parse options, stopping at the first non-option.
    while (i < argc && is_opt(argv[i])) {
        parse(&opts, argv[i]);
        i++;
    }

    // Attempt to read all other arguments as files.
    for (; offset < argc - i; offset++) {
        fp = fopen(argv[i + offset], "r");
        if (fp == NULL) {
            fprintf(stderr, "%s: %s: open: %s\n", argv[0], argv[i + offset], strerror(errno));
            had_error = true;
            continue;
        }

        counts = count(fp);
        if (ferror(fp)) {
            fprintf(stderr, "%s: %s: read: %s\n", argv[0], argv[i + offset], strerror(errno));
            fclose(fp);
            had_error = true;
            continue;
        }

        fclose(fp);
        display(&counts, &opts, argv[i + offset]);

        total.lines += counts.lines;
        total.words += counts.words;
        total.bytes += counts.bytes;
    }

    // Since offset is the current argument index excluding options, offset is
    // equal to the number of files attempted to be read at this point.
    if (offset == 0) {
        counts = count(fp);
        display(&counts, &opts, NULL);
    } else if (offset > 1) {
        display(&total, &opts, "total");
    }

    return had_error ? 1 : 0;
}
