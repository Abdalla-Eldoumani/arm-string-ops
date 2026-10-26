# Testing

## Running the tests

On AArch64 Linux:

```bash
make test
```

On x86-64 Linux or WSL, under QEMU:

```bash
make -f Makefile.wsl test
```

Both build and run `test/test_harness.c`. It exits 0 when every check passes and 1 otherwise.

## What the harness checks

There are 11 checks in two groups:

- Case conversion (5): upper and lower on a short mixed string, upper on a 62-byte string so the NEON loop runs, an empty buffer, and ASCII letters in a string with no non-ASCII bytes.
- UTF-8 (6): `neon_utf8_validate` and `neon_utf8_count_chars` on ASCII strings and on an empty string.

A failed check prints `FAIL` and skips the rest of its group.

The harness never passes invalid or multibyte UTF-8, so it passes even though both UTF-8 functions are placeholders (see [API.md](API.md)). Checks like these fail today and should pass once the functions are written:

```c
TEST_ASSERT(neon_utf8_validate("\xff\xfe", 2) == 0, "UTF-8 rejects invalid bytes");
TEST_ASSERT(neon_utf8_count_chars("caf\xc3\xa9", 5) == 4, "UTF-8 counts a 2-byte character once");
```

The case-conversion checks also leave gaps: none passes a buffer that starts off a 16-byte boundary on purpose, and none checks that bytes of 0x80 and above survive unchanged.

The harness ends by printing case-conversion and UTF-8 timings in MB/s. These are not part of the pass or fail result. Under QEMU they reflect the emulator, and the UTF-8 figure times a loop that checks nothing.

## Benchmarks

| Command | Program | Notes |
|---|---|---|
| `make benchmark` | `test/benchmark.c` | Native AArch64. Compares `neon_to_upper` and `neon_to_lower` with byte loops over `toupper` and `tolower`, and `neon_utf8_validate` with an ASCII-only C loop. |
| `make -f Makefile.wsl benchmark` | `test/benchmark.c` | Same program under QEMU. Slow. |
| `make -f Makefile.wsl qemu-benchmark` | `test/qemu_benchmark.c` | Smaller inputs and fewer iterations, sized for emulation. |

Only native runs on AArch64 hardware say anything about performance, and only for case conversion. Treat any UTF-8 timing as meaningless until the functions validate and count.

## Troubleshooting

- `qemu-aarch64: command not found`: install `qemu-user`.
- `aarch64-linux-gnu-gcc: command not found`: install `gcc-aarch64-linux-gnu`.
- `Exec format error` when running a test binary: the binary is AArch64. Run it with `qemu-aarch64`, or build natively on AArch64.
- Assembler errors about `.type` or `.size` on macOS: the sources use ELF directives and do not build for Mach-O.
