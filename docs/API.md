# API Reference

All four functions are declared in `include/arm_string_ops.h` with C linkage. None of them allocate memory or need a NUL-terminated string: they work on `len` bytes starting at `str`.

## Case conversion

### `void neon_to_upper(char *str, size_t len)`

Converts `a`-`z` to `A`-`Z` in place. Every other byte is left unchanged, including UTF-8 multibyte sequences, so `"café"` becomes `"CAFé"`.

Returns immediately when `len` is 0 or `str` is NULL.

```c
char text[] = "hello world";
neon_to_upper(text, strlen(text));   /* "HELLO WORLD" */
```

### `void neon_to_lower(char *str, size_t len)`

Converts `A`-`Z` to `a`-`z` in place, with the same rules as `neon_to_upper`.

```c
char text[] = "HELLO WORLD";
neon_to_lower(text, strlen(text));   /* "hello world" */
```

### How the case functions process a buffer

1. Convert one byte at a time until `str` reaches a 16-byte boundary.
2. Convert 16 bytes per iteration with NEON while at least 16 bytes remain.
3. Convert the remaining tail one byte at a time.

Any alignment works. A buffer shorter than 16 bytes, or one that never reaches a 16-byte boundary before its end, is handled entirely by the byte loop.

## UTF-8 functions (placeholders)

Both UTF-8 functions are unfinished. The assembly in `src/utf8_ops.S` loads the buffer but does not inspect it ("No actual validation" in the source comments). Do not rely on either function for non-ASCII input.

### `int neon_utf8_validate(const char *str, size_t len)`

Intended to return 1 for valid UTF-8 and 0 otherwise. What it does now:

- `len` is 0: returns 1, even when `str` is NULL.
- `str` is NULL and `len` is not 0: returns 0.
- Anything else: returns 1. Invalid input such as `"\xff\xfe"` is reported as valid.

### `size_t neon_utf8_count_chars(const char *str, size_t len)`

Intended to return the number of Unicode code points. What it does now:

- `str` is NULL or `len` is 0: returns 0.
- Anything else: returns `len`.

The result is correct only for pure ASCII. `"café €"` is 9 bytes and 6 characters, and the function returns 9.
