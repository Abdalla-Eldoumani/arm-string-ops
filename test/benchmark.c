// Times each function against the C loop it replaces.
#define _DEFAULT_SOURCE
#include <ctype.h>
#include <stdio.h>
#include <time.h>
#include "arm_string_ops.h"

enum { MAX_SIZE = 4 << 20, BYTES = 256 << 20 };

static char text[MAX_SIZE];
static volatile size_t counted; // volatile, or the compiler drops the C loop

static void c_to_upper(char *s, size_t n) {
    for (size_t i = 0; i < n; i++)
        s[i] = toupper((unsigned char)s[i]);
}

static void c_to_lower(char *s, size_t n) {
    for (size_t i = 0; i < n; i++)
        s[i] = tolower((unsigned char)s[i]);
}

static void c_count(char *s, size_t n) {
    size_t count = 0;
    for (size_t i = 0; i < n; i++)
        count += (s[i] & 0xC0) != 0x80;
    counted = count;
}

static void neon_count(char *s, size_t n) {
    counted = neon_utf8_count_chars(s, n);
}

static double gigabytes_per_second(void (*run)(char *, size_t), size_t size) {
    struct timespec a, b;
    clock_gettime(CLOCK_MONOTONIC, &a);
    for (size_t done = 0; done < BYTES; done += size)
        run(text, size);
    clock_gettime(CLOCK_MONOTONIC, &b);
    return BYTES / 1e9 / (b.tv_sec - a.tv_sec + (b.tv_nsec - a.tv_nsec) / 1e9);
}

int main(void) {
    static const struct {
        const char *name;
        void (*neon)(char *, size_t), (*c)(char *, size_t);
    } rows[] = {
        {"to_upper", neon_to_upper, c_to_upper},
        {"to_lower", neon_to_lower, c_to_lower},
        {"count_chars", neon_count, c_count},
    };
    for (int i = 0; i < MAX_SIZE; i++)
        text[i] = "The quick brown fox jumps over the lazy dog. "[i % 45];

    for (size_t size = 16 << 10; size <= MAX_SIZE; size *= 16)
        for (int i = 0; i < 3; i++)
            printf("%-12s %5zu KB   NEON %6.2f GB/s   C %6.2f GB/s\n", rows[i].name, size >> 10,
                   gigabytes_per_second(rows[i].neon, size), gigabytes_per_second(rows[i].c, size));
}
