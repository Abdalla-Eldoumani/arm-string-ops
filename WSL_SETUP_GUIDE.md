# Building and Testing in WSL

These steps build the library on Windows through WSL2 by cross-compiling for AArch64 and running the tests under QEMU user mode. They assume an Ubuntu or other Debian-based distribution.

QEMU runs the AArch64 code correctly but slowly, so it is good for checking results and not for measuring speed.

## 1. Check WSL

From a Windows command prompt (CMD):

```bat
wsl --version
wsl -l -v
```

The distribution should show version 2. Open it with `wsl -d Ubuntu`.

## 2. Install the tools

Inside WSL:

```bash
sudo apt update
sudo apt install -y build-essential git gcc-aarch64-linux-gnu qemu-user libc6-arm64-cross
```

Check them:

```bash
aarch64-linux-gnu-gcc --version
qemu-aarch64 --version
```

## 3. Get the source

Clone into the WSL filesystem:

```bash
git clone https://github.com/Abdalla-Eldoumani/arm-string-ops.git ~/arm-string-ops
cd ~/arm-string-ops
```

If the project is already on your Windows drive, copy it in instead:

```bash
cp -r /mnt/c/Users/<you>/path/to/arm-string-ops/ ~/arm-string-ops
cd ~/arm-string-ops
```

## 4. Build and run the tests

```bash
make -f Makefile.wsl tests    # static library, test harness, both benchmarks
make -f Makefile.wsl test     # run the test harness under qemu-aarch64
```

The harness ends with `All tests PASSED!` and exits 0. The two UTF-8 functions pass only because the tests use ASCII input; both are placeholders (see [docs/API.md](docs/API.md)).

The harness and the benchmarks also print MB/s figures. Under QEMU these measure the emulator, not the library.

`Makefile.wsl` builds only `build/libarm_string_ops.a` and puts object files in `src/`. For the shared library, see [docs/BUILDING.md](docs/BUILDING.md).

## 5. Try it from your own program

```bash
cat > demo.c << 'EOF'
#include <stdio.h>
#include <string.h>
#include "arm_string_ops.h"

int main(void) {
    char text[] = "Hello World 123!";
    neon_to_upper(text, strlen(text));
    printf("%s\n", text);
    neon_to_lower(text, strlen(text));
    printf("%s\n", text);
    return 0;
}
EOF

aarch64-linux-gnu-gcc -static -Iinclude -o demo demo.c build/libarm_string_ops.a
qemu-aarch64 ./demo
```

Expected output:

```
HELLO WORLD 123!
hello world 123!
```

## Troubleshooting

- `aarch64-linux-gnu-gcc: command not found`: install `gcc-aarch64-linux-gnu`.
- `qemu-aarch64: command not found`: install `qemu-user`.
- `Exec format error`: the binary is AArch64. Run it with `qemu-aarch64 ./name`.
