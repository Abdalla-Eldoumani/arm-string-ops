#ifndef ARM_STRING_OPS_H
#define ARM_STRING_OPS_H

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

// In place, a-z and A-Z only. Every other byte stays as it was.
void neon_to_upper(char *str, size_t len);
void neon_to_lower(char *str, size_t len);

// How many characters the UTF-8 text holds. It doesn't check that the text is valid.
size_t neon_utf8_count_chars(const char *str, size_t len);

#ifdef __cplusplus
}
#endif

#endif
