# arm-string-ops

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

ASCII case conversion for AArch64, written in assembly with NEON SIMD instructions, plus two UTF-8 functions that are not finished yet. It builds as a static and a shared C library.

## API

```c
#include "arm_string_ops.h"

void   neon_to_upper(char *str, size_t len);                 /* in place */
void   neon_to_lower(char *str, size_t len);                 /* in place */
int    neon_utf8_validate(const char *str, size_t len);      /* see below */
size_t neon_utf8_count_chars(const char *str, size_t len);   /* see below */
```

`neon_to_upper` and `neon_to_lower` change only `a`-`z` or `A`-`Z`; every other byte, including UTF-8 multibyte sequences, is left as is. They return early on a NULL pointer or zero length.

The UTF-8 functions do not do what their names say yet:

- `neon_utf8_validate` returns 0 for a NULL pointer with a nonzero length and 1 for everything else. It reads the buffer but checks nothing, so invalid UTF-8 is reported as valid.
- `neon_utf8_count_chars` returns the byte length, which equals the character count only for pure ASCII. `"café €"` (9 bytes, 6 characters) returns 9.

[docs/API.md](docs/API.md) has more detail on each function.

## How it works

The case functions in `src/case_ops.S` convert bytes one at a time until the pointer is 16-byte aligned, then handle 16 bytes per iteration: two `cmge` compares build a mask of the bytes inside the letter range, the mask is ANDed with 32, and the result is subtracted from (upper) or added to (lower) the block. Any tail shorter than 16 bytes is converted one byte at a time. The compares are signed, so bytes of 0x80 and above never match the letter range.

Both files follow AAPCS64 and use ELF directives (`.type`, `.size`), so they assemble for Linux on AArch64 but not for macOS (Mach-O).

## Build

On an AArch64 Linux machine (Raspberry Pi 4 or 5 with a 64-bit OS, Graviton, and so on) with GCC and binutils:

```bash
make            # build/libarm_string_ops.a and build/libarm_string_ops.so
make test       # build and run test/test_harness.c
make benchmark  # build and run test/benchmark.c
make install    # copy the libraries and header to /usr/local (uses sudo)
```

`make debug` and `make release` build with debug symbols or stripped libraries, and `make check-arch` reports whether `/proc/cpuinfo` lists NEON (`asimd`).

On x86-64 Linux or WSL, cross-compile and run under QEMU user mode:

```bash
sudo apt install gcc-aarch64-linux-gnu qemu-user libc6-arm64-cross
make -f Makefile.wsl tests            # build the library, tests and benchmarks
make -f Makefile.wsl test             # run the test harness under qemu-aarch64
make -f Makefile.wsl qemu-benchmark   # shorter benchmark sized for emulation
```

`Makefile.wsl` writes its object files next to the sources in `src/`. [WSL_SETUP_GUIDE.md](WSL_SETUP_GUIDE.md) and [docs/BUILDING.md](docs/BUILDING.md) cover setup in more detail.

To link against the library:

```bash
gcc -O2 -Iinclude -o myapp myapp.c -Lbuild -larm_string_ops
```

## Tests and benchmarks

`test/test_harness.c` has 11 checks: case conversion on short, long, empty and mixed ASCII strings, and the UTF-8 functions on ASCII input only. All pass, but because no test uses invalid or multibyte UTF-8, they do not catch the gaps described above.

`test/benchmark.c` times the NEON functions against loops over `toupper` and `tolower` (and the UTF-8 functions on their own). No results are quoted here, because QEMU numbers say nothing about hardware performance and the UTF-8 timings measure a loop that validates nothing. Run `make benchmark` on AArch64 hardware for case-conversion figures.

## Limitations

- UTF-8 validation and character counting are placeholders (see API).
- ASCII only: case conversion ignores accented and non-Latin letters.
- Linux on AArch64 only.
- `bindings/rust/lib.rs` is a single source file with no `Cargo.toml` or build script, so it cannot be built as a crate as it stands.

## Layout

```
include/arm_string_ops.h   public header
src/case_ops.S             neon_to_upper, neon_to_lower
src/utf8_ops.S             neon_utf8_validate, neon_utf8_count_chars
test/                      test harness and benchmarks
bindings/rust/lib.rs       Rust FFI wrapper (unpackaged)
docs/                      API, build and testing notes
Makefile                   native AArch64 build
Makefile.wsl               cross build and QEMU runs
```

## License

MIT. See [LICENSE](LICENSE).
