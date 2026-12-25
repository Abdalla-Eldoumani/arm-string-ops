.text
.align 4

// Function: neon_utf8_count_chars
// Parameters: x0 = str (const char*), x1 = len (size_t)
// Returns: x0 = how many characters the text holds
//
// Every character has exactly one byte that isn't 0x80 to 0xBF. As signed numbers those
// are -128 to -65, so counting the bytes above -65 counts the characters.
.global neon_utf8_count_chars
.type neon_utf8_count_chars, %function
neon_utf8_count_chars:
    mov     x2, x0
    mov     x0, #0
    cbz     x2, .Lcount_ret
    movi    v1.16b, #0xBF

.Lcount_loop:
    cmp     x1, #16
    b.lo    .Lcount_tail
    ld1     {v0.16b}, [x2], #16
    cmgt    v0.16b, v0.16b, v1.16b  // -1 where a character starts, 0 elsewhere
    addv    b0, v0.16b
    smov    x3, v0.b[0]
    sub     x0, x0, x3
    sub     x1, x1, #16
    b       .Lcount_loop

.Lcount_tail:
    cbz     x1, .Lcount_ret
    ldrsb   w3, [x2], #1
    cmn     w3, #65
    cinc    x0, x0, gt
    sub     x1, x1, #1
    b       .Lcount_tail

.Lcount_ret:
    ret
.size neon_utf8_count_chars, . - neon_utf8_count_chars
