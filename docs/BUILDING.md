# Building

The assembly uses ELF directives and AAPCS64, so the library builds for Linux on AArch64 only. Build natively on an AArch64 machine, or cross-compile on x86-64 Linux (including WSL) and run under QEMU user mode.

## Native AArch64 Linux

Requires GCC and binutils.

```bash
make                # build/libarm_string_ops.a and build/libarm_string_ops.so
make test           # build and run test/test_harness.c
make benchmark      # build and run test/benchmark.c
```

Other targets in `Makefile`:

| Target | What it does |
|---|---|
| `tests` | Build the test harness and benchmark without running them |
| `debug` | Build with `-g -O0` |
| `release` | Build, then strip both libraries |
| `install` / `uninstall` | Copy the libraries and header to `/usr/local` or remove them (uses `sudo`) |
| `check-arch` | Report whether `/proc/cpuinfo` lists `asimd` (NEON) |
| `info` | Print the flags and tools in use |
| `clean` | Remove `build/` |

Objects go to `build/obj/`, libraries and test binaries to `build/`.

## Cross-compiling on x86-64 Linux or WSL

Install the cross toolchain and QEMU:

```bash
sudo apt install gcc-aarch64-linux-gnu qemu-user libc6-arm64-cross
```

Use `Makefile.wsl`, which calls the `aarch64-linux-gnu-` tools and links test programs statically:

```bash
make -f Makefile.wsl tests            # library, test harness, both benchmarks
make -f Makefile.wsl test             # run the test harness under qemu-aarch64
make -f Makefile.wsl qemu-benchmark   # shorter benchmark sized for emulation
make -f Makefile.wsl clean
```

`Makefile.wsl` builds only the static library, and it writes object files next to the sources in `src/`. To build the shared library as well, run the main Makefile with the cross tools:

```bash
make CC=aarch64-linux-gnu-gcc AS=aarch64-linux-gnu-as AR=aarch64-linux-gnu-ar
```

## Checking the build

```bash
aarch64-linux-gnu-nm build/libarm_string_ops.a | grep neon_   # use plain nm on AArch64
file build/libarm_string_ops.so
```

`nm` lists four `T` symbols: `neon_to_upper`, `neon_to_lower`, `neon_utf8_validate` and `neon_utf8_count_chars`. `file` reports the shared library as `ELF 64-bit LSB shared object, ARM aarch64`.

## Linking

With both libraries in `build/`, `-larm_string_ops` picks the shared one:

```bash
gcc -O2 -Iinclude -o myapp myapp.c -Lbuild -larm_string_ops
LD_LIBRARY_PATH=build ./myapp
```

To link statically, name the archive directly:

```bash
gcc -O2 -Iinclude -o myapp myapp.c build/libarm_string_ops.a
```

When cross-compiling, use `aarch64-linux-gnu-gcc -static` and run the result with `qemu-aarch64`.
