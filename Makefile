# On 64-bit ARM Linux this builds and runs with the machine's own tools. Anywhere else it
# cross-compiles and runs under qemu-aarch64.
ifeq ($(shell uname -m),aarch64)
CC := gcc
AR := ar
else
CC := aarch64-linux-gnu-gcc
AR := aarch64-linux-gnu-ar
LINK := -static
RUN := qemu-aarch64
endif
CFLAGS := -O2 -std=c99 -Wall -Wextra -Iinclude

LIB := build/libarm_string_ops
OBJECTS := build/case_ops.o build/utf8_ops.o

.PHONY: all test demo benchmark clean

all: $(LIB).a $(LIB).so

build:
	mkdir -p $@

build/%.o: src/%.S | build
	$(CC) -c $< -o $@

$(LIB).a: $(OBJECTS)
	$(AR) rcs $@ $^

$(LIB).so: $(OBJECTS)
	$(CC) -shared -Wl,-soname,$(notdir $@) $^ -o $@

build/demo: demo.c
build/test: test/test.c
build/benchmark: test/benchmark.c
build/demo build/test build/benchmark: include/arm_string_ops.h $(LIB).a
	$(CC) $(CFLAGS) $(LINK) $(filter %.c,$^) $(LIB).a -o $@

test: build/test
	$(RUN) build/test

demo: build/demo
	$(RUN) build/demo "Fifteen letters, café €"

benchmark: build/benchmark
	$(RUN) build/benchmark

clean:
	rm -rf build
