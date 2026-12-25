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

```bash
sudo apt install make gcc-aarch64-linux-gnu qemu-user
git clone https://github.com/Abdalla-Eldoumani/arm-string-ops
cd arm-string-ops
make demo
make test
```

That's for a PC with Ubuntu, or Ubuntu inside WSL, where everything runs in `qemu-aarch64`. A 64-bit ARM machine, such as a Raspberry Pi with a 64-bit system, only needs `make` and `gcc` and runs it directly. Plain `make` builds `build/libarm_string_ops.a` for your own program, and the header is in `include`.

## How it works

The case functions in `src/case_ops.S` convert bytes one at a time until the pointer is 16-byte aligned, then handle 16 bytes per iteration: two `cmge` compares build a mask of the bytes inside the letter range, the mask is ANDed with 32, and the result is subtracted from (upper) or added to (lower) the block. Any tail shorter than 16 bytes is converted one byte at a time. The compares are signed, so bytes of 0x80 and above never match the letter range.

The count in `src/utf8_ops.S` is simpler. Every character in UTF-8 has exactly one byte that isn't between 0x80 and 0xBF, so it counts those.

## The bug with 15 bytes left

The first version crashed on `"fifteen letters"`. The 16-byte loop asked whether 15 more bytes would fit where it needed 16, so with exactly 15 left it did a whole block anyway and ended up one byte past the end. The loop after it only stops when it lands exactly on the end, so it kept changing letters in whatever came next until it reached memory it couldn't touch. My 11 tests passed the whole time, because none of them left 15 bytes over.

`make test` now runs every length from 0 to 300 at every alignment from 0 to 63. The strings end in the last 64 bytes before a page that isn't mapped, so running past the end crashes the test, and the converted text has to match libc's `toupper` or `tolower`. Change the `#16` under `.Lupper_aligned` in `src/case_ops.S` back to `#15` and it prints `neon_to_upper crashed on 15 bytes at alignment 0`.

## What it doesn't do

Only the 26 English letters change case, which is why the é in the picture stays small. The count doesn't check that the text is valid UTF-8. The files use ELF directives, so they assemble on Linux but not on a Mac.

`make benchmark` times each function against a plain C loop. No results are quoted here, because QEMU numbers say nothing about hardware performance.

MIT licensed, see [LICENSE](LICENSE).
