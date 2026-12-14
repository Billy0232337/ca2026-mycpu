
.text

.globl quiz_mulu
.type quiz_mulu, @function
quiz_mulu:
    li      t0, 0
    bgeu    a0, a1, .Lmulu_loop
    mv      t1, a0
    mv      a0, a1
    mv      a1, t1

.Lmulu_loop:
    # Accumulate one nibble before advancing both operands.
    andi    t1, a1, 1
    beqz    t1, 1f
    add     t0, t0, a0
1:
    .irp bit, 1, 2, 3
    andi    t1, a1, (1 << \bit)
    beqz    t1, 1f
    slli    t1, a0, \bit
    add     t0, t0, t1
1:
    .endr
    slli    a0, a0, 4
    srli    a1, a1, 4
    bnez    a1, .Lmulu_loop

    mv      a0, t0
    ret
.size quiz_mulu, .-quiz_mulu


.globl quiz_qmul15
.type quiz_qmul15, @function
quiz_qmul15:
    # In a signed 16-bit multiplier, bit 15 has weight -32768.
    li      t0, 0
    bgez    a1, 1f
    slli    t0, a0, 15
    neg     t0, t0
1:
    andi    t1, a1, 1
    beqz    t1, 1f
    add     t0, t0, a0
1:
    .irp bit, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14
    slli    t1, a1, (31 - \bit)
    bgez    t1, 1f
    slli    t1, a0, \bit
    add     t0, t0, t1
1:
    .endr

    # Arithmetic shift floors. Add 16384 for nonnegative products,
    # 16383 for negative ones so exact ties round away from zero.
    srai    t1, t0, 31
    li      t2, 0x4000
    add     t0, t0, t1
    add     t0, t0, t2
    srai    a0, t0, 15
    ret
.size quiz_qmul15, .-quiz_qmul15


.globl quiz_udivmod
.type quiz_udivmod, @function
quiz_udivmod:
    mv      t0, a0
    li      a0, 0
    bltu    t0, a1, .Ldiv_done

    # Align to the highest nonzero quotient nibble. Only shift the
    # divisor if the result will fit in the remaining dividend.
    li      t2, 1
    .irp step, 16, 8, 4
    srli    t1, t0, \step
    bltu    t1, a1, 1f
    slli    a1, a1, \step
    slli    t2, t2, \step
1:
    .endr

.Ldiv_loop:
    # Try 8, 4, 2 and 1 times the aligned divisor, in that order.
    .irp bit, 3, 2, 1
    srli    t1, t0, \bit
    bltu    t1, a1, 1f
    slli    t1, a1, \bit
    sub     t0, t0, t1
    slli    t1, t2, \bit
    or      a0, a0, t1
1:
    .endr
    bltu    t0, a1, .Ldiv_skip
    sub     t0, t0, a1
    or      a0, a0, t2
.Ldiv_skip:
    srli    a1, a1, 4
    srli    t2, t2, 4
    bnez    t2, .Ldiv_loop

.Ldiv_done:
    mv      a1, t0
    ret
.size quiz_udivmod, .-quiz_udivmod


.globl quiz_isqrt
.type quiz_isqrt, @function
quiz_isqrt:
    mv      a1, a0
    li      a0, 0
    li      t0, 0x40000000

    # Each group extracts four root bits from eight input bits.
    # Skip a group when even its lowest trial bit is too large.
.Lsqrt_align:
    srli    t1, t0, 6
    bgeu    a1, t1, .Lsqrt_loop
    srli    t0, t0, 8
    bnez    t0, .Lsqrt_align
    ret

.Lsqrt_loop:
    .rept 4
    add     t1, a0, t0
    srli    a0, a0, 1
    bltu    a1, t1, 1f
    sub     a1, a1, t1
    add     a0, a0, t0
1:
    srli    t0, t0, 2
    .endr
    bnez    t0, .Lsqrt_loop
    ret
.size quiz_isqrt, .-quiz_isqrt


.globl quiz_smin
.type quiz_smin, @function
quiz_smin:
    slt     t0, a0, a1
    neg     t0, t0
    xor     t1, a0, a1
    and     t1, t1, t0
    xor     a0, a1, t1
    ret
.size quiz_smin, .-quiz_smin


.globl quiz_clz5
.type quiz_clz5, @function
quiz_clz5:
    # Binary search for the highest set bit. Each path encodes its
    # own count, so there is no running sum or input normalization.
    .macro clz_range low, width
    .if \width == 2
    # The highest bit is low or low+1. The sign mask subtracts one
    # from the count if it is the upper bit of the pair.
    .if \low != 30
    slli    a0, a0, (30 - \low)
    .endif
    srai    a0, a0, 31
    addi    a0, a0, (31 - \low)
    ret
    .else
    srli    t0, a0, (\low + \width / 2)
    bnez    t0, .Lhigh\@
    clz_range \low, (\width / 2)
.Lhigh\@:
    clz_range (\low + \width / 2), (\width / 2)
    .endif
    .endm

    clz_range 0, 32
    .purgem clz_range
.size quiz_clz5, .-quiz_clz5
