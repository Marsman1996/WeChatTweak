.text
.p2align 2

// Source for config.json's revokeHighlight payload, specific to build 270416.
// Build with xcrun clang -target arm64-apple-macos12 -march=armv8.1-a -c.
// The payload occupies verified zero padding before __TEXT,__text.
// The counter and 128 message IDs occupy the zero-filled tail of __DATA.
.set CODE, 0x16000
.set STATE, 0x9e26000
.set TEXT_MODEL, 0x95476d8

.macro branch_to target
    .long 0x14000000 | (((\target - CODE - (. - _code)) >> 2) & 0x3ffffff)
.endm

.macro load_state
    .long 0x90000009 | ((((STATE - CODE) >> 12) & 3) << 29) | ((((STATE - CODE) >> 14) & 0x7ffff) << 5)
.endm

// Leaves x0-x8 and all callee-saved registers untouched.
.macro find_recall miss, match
    ldr     x11, [x20, #0x230]
    cbz     x11, \miss
    ldr     x12, [x11]
    .long   0x9000000d | ((((TEXT_MODEL & ~0xfff) - CODE) >> 12 & 3) << 29) | ((((TEXT_MODEL & ~0xfff) - CODE) >> 14 & 0x7ffff) << 5)
    add     x13, x13, #(TEXT_MODEL & 0xfff)
    cmp     x12, x13
    b.ne    \miss
    ldr     x11, [x11, #0x1b0]
    cbz     x11, \miss
    load_state
    ldar    x10, [x9]
    cbz     x10, \miss
    mov     x13, #128
    cmp     x10, x13
    csel    x10, x10, x13, lo
    add     x9, x9, #8
1:
    ldar    x12, [x9]
    cmp     x12, x11
    b.eq    \match
    add     x9, x9, #8
    subs    w10, w10, #1
    b.ne    1b
    b       \miss
.endm

.globl _code
.globl _capture_recall
.globl _paint_gate
.globl _paint_color
_code:
_capture_recall:
    cbz     x0, 2f
    load_state
    mov     x10, #1
    ldadd   x10, x11, [x9]
    and     x11, x11, #127
    add     x9, x9, #8
    add     x9, x9, x11, lsl #3
    stlr    x0, [x9]
2:
    // Keep the notice while preventing replacement of the original message.
    str     xzr, [x19, #0x1c8]
    branch_to 0x466763c

_paint_gate:
    find_recall 3f, 4f
3:
    ldr     x0, [x0, #0x260]
    branch_to 0x5efe8c
4:
    // Run the existing color drawing even when no animation is in progress.
    branch_to 0x5efe9c

_paint_color:
    find_recall 5f, 6f
5:
    add     x2, x20, #0x250
    ret
6:
    adr     x2, _preview_color
    ret

.p2align 2
_preview_color:
    // QColor in RGB form with a translucent yellow fill.
    .long 1
    .short 0x5800, 0xffff, 0xd900, 0x3000, 0
