#include <stdio.h>
#include <string.h>
#include "arm_string_ops.h"

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "usage: %s TEXT\n", argv[0]);
        return 1;
    }
    char *text = argv[1];
    size_t len = strlen(text);

    neon_to_upper(text, len);
    puts(text);
    neon_to_lower(text, len);
    puts(text);
    printf("%zu characters in %zu bytes\n", neon_utf8_count_chars(text, len), len);
}
