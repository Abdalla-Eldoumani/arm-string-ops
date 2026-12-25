// Every length from 0 to 300 at every alignment from 0 to 63. The strings end in the last 64 bytes
// before a page that isn't mapped, so a function that runs past the end crashes here.
#define _DEFAULT_SOURCE
#include <ctype.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
#include "arm_string_ops.h"

enum { MAX_LEN = 300, ALIGNMENTS = 64, WINDOW = 512 };

static char *edge;   // the page that isn't mapped starts here
static char *window; // the last 512 bytes before it, strings and the bytes around them
static const char *name;
static size_t len, align;
static int strings;

static void failed(const char *how) {
    printf("%s %s on %zu bytes at alignment %zu\n", name, how, len, align);
    exit(1);
}

static void crashed(int sig) {
    (void)sig;
    failed("crashed");
}

static char *place(void) {
    char *str = edge - len;
    return str - ((uintptr_t)str - align) % ALIGNMENTS;
}

static void check_case(const char *function, void (*convert)(char *, size_t), int (*libc)(int)) {
    static const char borders[] = "azAZ`{@[\x7f\x80\xe1\xfa\xdf";
    char expected[WINDOW];
    name = function;
    strings = 0;
    for (align = 0; align < ALIGNMENTS; align++)
        for (len = 0; len <= MAX_LEN; len++, strings++) {
            char *str = place();
            for (int i = 0; i < WINDOW; i++) {
                int r = rand();
                window[i] = r & 1 ? r >> 8 : borders[(r >> 8) % (sizeof borders - 1)];
            }
            memcpy(expected, window, WINDOW);
            for (size_t i = 0; i < len; i++)
                expected[str - window + i] = libc((unsigned char)str[i]);
            convert(str, len);
            if (memcmp(window, expected, WINDOW))
                failed("is wrong");
        }
    printf("%-22s %d strings, all the same as libc\n", name, strings);
}

static void check_count(void) {
    static const char *chars[] = {"A", "\xc3\xa9", "\xe2\x82\xac", "\xf0\x9f\x98\x80", "\xc2\xbf"};
    name = "neon_utf8_count_chars";
    strings = 0;
    for (align = 0; align < ALIGNMENTS; align++)
        for (len = 0; len <= MAX_LEN; len++, strings++) {
            char *str = place();
            size_t put = 0;
            memset(window, 'x', WINDOW);
            for (size_t i = 0; i < len; put++) {
                const char *c = chars[(rand() >> 8) % 5];
                if (strlen(c) > len - i)
                    c = "A";
                memcpy(str + i, c, strlen(c));
                i += strlen(c);
            }
            if (neon_utf8_count_chars(str, len) != put)
                failed("is wrong");
        }
    printf("%-22s %d strings, all counted right\n", name, strings);
}

int main(void) {
    size_t page = sysconf(_SC_PAGESIZE);
    char *map = mmap(NULL, 2 * page, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (map == MAP_FAILED || mprotect(map + page, page, PROT_NONE)) {
        perror("mmap");
        return 1;
    }
    edge = map + page;
    window = edge - WINDOW;
    signal(SIGSEGV, crashed);

    check_case("neon_to_upper", neon_to_upper, toupper);
    check_case("neon_to_lower", neon_to_lower, tolower);
    check_count();
}
