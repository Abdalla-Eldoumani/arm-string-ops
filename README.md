# arm-string-ops

Upper case, lower case and a character count for C strings, written in ARM assembly. They use NEON, the instructions that handle 16 bytes in one go, so they suit a C program on 64-bit ARM Linux that has a lot of text to get through.

![make demo converts a line with an accent and a euro sign in it, and make test checks 19264 strings for each function](docs/terminal.png)

```c
#include "arm_string_ops.h"

void   neon_to_upper(char *str, size_t len);                 /* in place */
void   neon_to_lower(char *str, size_t len);                 /* in place */
size_t neon_utf8_count_chars(const char *str, size_t len);   /* "café €" is 6 */
```

## Run it

A Raspberry Pi 4 or 5 with a 64-bit system, or any other 64-bit ARM Linux machine, only needs `make` and `gcc`. A PC with Ubuntu also needs a cross compiler and an emulator. On Windows, do it inside WSL.

```bash
sudo apt install make gcc-aarch64-linux-gnu qemu-user
```

The Makefile looks at which kind of machine it's on, so the rest is the same on both.

```bash
git clone https://github.com/Abdalla-Eldoumani/arm-string-ops
cd arm-string-ops
make demo
make test
```

Plain `make` builds `build/libarm_string_ops.a` and `build/libarm_string_ops.so`. Your own program then links like this:

```bash
gcc -Iinclude myapp.c build/libarm_string_ops.a -o myapp
```

## How it works

The case functions in `src/case_ops.S` convert bytes one at a time until the pointer is 16-byte aligned, then handle 16 bytes per iteration: two `cmge` compares build a mask of the bytes inside the letter range, the mask is ANDed with 32, and the result is subtracted from (upper) or added to (lower) the block. Any tail shorter than 16 bytes is converted one byte at a time. The compares are signed, so bytes of 0x80 and above never match the letter range.

The count in `src/utf8_ops.S` is simpler. Every character in UTF-8 has exactly one byte that isn't between 0x80 and 0xBF, so it counts those.

## The bug with 15 bytes left

The first version crashed on `"fifteen letters"`. The 16-byte loop asked whether 15 more bytes would fit where it needed 16, so with exactly 15 left it did a whole block anyway and ended up one byte past the end. The loop after it only stops when it lands exactly on the end, so it kept changing letters in whatever came next until it reached memory it couldn't touch. My 11 tests passed the whole time, because none of them left 15 bytes over.

`make test` now runs every length from 0 to 300 at every alignment from 0 to 63. The strings end in the last 64 bytes before a page that isn't mapped, so running past the end crashes the test, and every answer is compared with libc's `toupper` or `tolower`. Change the `#16` under `.Lupper_aligned` in `src/case_ops.S` back to `#15` and it prints `neon_to_upper crashed on 15 bytes at alignment 0`.

## What it doesn't do

Only the 26 English letters change case, which is why the é in the picture stays small. The count doesn't check that the text is valid UTF-8. The files use ELF directives, so they assemble on Linux but not on a Mac.

`make benchmark` times each function against a plain C loop. No results are quoted here, because QEMU numbers say nothing about hardware performance.

MIT licensed, see [LICENSE](LICENSE).
