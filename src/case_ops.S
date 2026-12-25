.text
.align 4

// Both functions go one byte at a time until the pointer is 16-byte aligned, then 16 bytes at a
// time, then one at a time for whatever is left. The compares are signed, so a byte of 0x80 or
// more is negative and never counts as a letter.

// Function: neon_to_upper
// Parameters: x0 = str (char*), x1 = len (size_t)
.global neon_to_upper
.type neon_to_upper, %function
neon_to_upper:
    cbz     x1, .Lupper_ret
    cbz     x0, .Lupper_ret
    add     x3, x0, x1          // end of the string

    movi    v16.16b, #'a'
    movi    v17.16b, #'z'
    movi    v18.16b, #32        // 'a' - 'A'

    ands    x4, x0, #15
    beq     .Lupper_aligned

.Lupper_head:
    ldrb    w5, [x0]
    cmp     w5, #'a'
    blt     .Lupper_head_skip
    cmp     w5, #'z'
    bgt     .Lupper_head_skip
    sub     w5, w5, #32
    strb    w5, [x0]
.Lupper_head_skip:
    add     x0, x0, #1
    cmp     x0, x3
    beq     .Lupper_ret
    tst     x0, #15
    bne     .Lupper_head

.Lupper_aligned:
    add     x4, x0, #16
    cmp     x4, x3
    bgt     .Lupper_tail

.Lupper_loop:
    ld1     {v0.16b}, [x0]
    cmge    v1.16b, v0.16b, v16.16b  // >= 'a'
    cmge    v2.16b, v17.16b, v0.16b  // <= 'z'
    and     v3.16b, v1.16b, v2.16b   // all ones where it is a letter
    and     v4.16b, v18.16b, v3.16b  // 32 for a letter, 0 for the rest
    sub     v0.16b, v0.16b, v4.16b
    st1     {v0.16b}, [x0]
    add     x0, x0, #16
    add     x4, x0, #16
    cmp     x4, x3
    ble     .Lupper_loop

.Lupper_tail:
    cmp     x0, x3
    beq     .Lupper_ret
.Lupper_tail_loop:
    ldrb    w5, [x0]
    cmp     w5, #'a'
    blt     .Lupper_tail_skip
    cmp     w5, #'z'
    bgt     .Lupper_tail_skip
    sub     w5, w5, #32
    strb    w5, [x0]
.Lupper_tail_skip:
    add     x0, x0, #1
    cmp     x0, x3
    bne     .Lupper_tail_loop

.Lupper_ret:
    ret
.size neon_to_upper, . - neon_to_upper

// Function: neon_to_lower
// Parameters: x0 = str (char*), x1 = len (size_t)
.global neon_to_lower
.type neon_to_lower, %function
neon_to_lower:
    cbz     x1, .Llower_ret
    cbz     x0, .Llower_ret
    add     x3, x0, x1          // end of the string

    movi    v16.16b, #'A'
    movi    v17.16b, #'Z'
    movi    v18.16b, #32        // 'a' - 'A'

    ands    x4, x0, #15
    beq     .Llower_aligned

.Llower_head:
    ldrb    w5, [x0]
    cmp     w5, #'A'
    blt     .Llower_head_skip
    cmp     w5, #'Z'
    bgt     .Llower_head_skip
    add     w5, w5, #32
    strb    w5, [x0]
.Llower_head_skip:
    add     x0, x0, #1
    cmp     x0, x3
    beq     .Llower_ret
    tst     x0, #15
    bne     .Llower_head

.Llower_aligned:
    add     x4, x0, #16
    cmp     x4, x3
    bgt     .Llower_tail

.Llower_loop:
    ld1     {v0.16b}, [x0]
    cmge    v1.16b, v0.16b, v16.16b  // >= 'A'
    cmge    v2.16b, v17.16b, v0.16b  // <= 'Z'
    and     v3.16b, v1.16b, v2.16b   // all ones where it is a letter
    and     v4.16b, v18.16b, v3.16b  // 32 for a letter, 0 for the rest
    add     v0.16b, v0.16b, v4.16b
    st1     {v0.16b}, [x0]
    add     x0, x0, #16
    add     x4, x0, #16
    cmp     x4, x3
    ble     .Llower_loop

.Llower_tail:
    cmp     x0, x3
    beq     .Llower_ret
.Llower_tail_loop:
    ldrb    w5, [x0]
    cmp     w5, #'A'
    blt     .Llower_tail_skip
    cmp     w5, #'Z'
    bgt     .Llower_tail_skip
    add     w5, w5, #32
    strb    w5, [x0]
.Llower_tail_skip:
    add     x0, x0, #1
    cmp     x0, x3
    bne     .Llower_tail_loop

.Llower_ret:
    ret
.size neon_to_lower, . - neon_to_lower
