// SPDX-License-Identifier: MIT
// quiz-sine: write the routines of Problem D of the quiz here, in RV32I
// assembly. The contracts are in quiz-sine.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// The harness gives no table: the coefficients A, B and C of quiz_sinq are yours
// to derive and to place (quiz-sine.h says how), and so is Q = 1024.

.text

.globl quiz_f32_to_bf16
.type quiz_f32_to_bf16, @function
quiz_f32_to_bf16:
    srli    t0, a0, 16
    andi    t0, t0, 1

    li      t1, 0x7fff
    add     t1, t1, t0
    add     a0, a0, t1
    srli    a0, a0, 16
    ret
.size quiz_f32_to_bf16, .-quiz_f32_to_bf16


.globl quiz_fold
.type quiz_fold, @function
quiz_fold:
    srli    a1, a0, 11
    andi    a1, a1, 1

    andi    a0, a0, 2047
    li      t0, 1024
    bleu    a0, t0, .Lfold_done

    slli    t0, t0, 1
    sub     a0, t0, a0

.Lfold_done:
    ret
.size quiz_fold, .-quiz_fold


.globl quiz_mulq15
.type quiz_mulq15, @function
quiz_mulq15:
    # x*y fits in 32 bits, so the smaller factor has at most 16 bits.
    bgeu    a0, a1, .Lmulq_start
    mv      t1, a0
    mv      a0, a1
    mv      a1, t1

.Lmulq_start:
    # Local entry for sinq. Requires a1 < 2^16 and preserves a1 through a3.
    andi    t0, a1, 1
    neg     t0, t0
    and     t0, t0, a0

    # Check for leading zero groups every three bits. Bit 15 is
    # already the last bit, so its own test is sufficient.
    .irp bit, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15
    .if (\bit % 3) == 0 && \bit < 15
    srli    t1, a1, \bit
    beqz    t1, .Lmulq_done
    .endif
    slli    t1, a1, (31 - \bit)
    bgez    t1, 1f
    slli    t1, a0, \bit
    add     t0, t0, t1
1:
    .endr
.Lmulq_done:
    srli    a0, t0, 15
    ret
.size quiz_mulq15, .-quiz_mulq15


.globl quiz_sinq
.type quiz_sinq, @function
quiz_sinq:
    # Keep the return address in a2 across the first two products.
    mv      a2, ra
    mv      a1, a0
    slli    a0, a0, 10         # u*u = (x << 10) * x
    jal     ra, .Lmulq_start
    mv      a3, a1             # Save x for the last product
    mv      a1, a0             # u2

    # C = 2269 = 9 * (256 - 4) + 1
    slli    t0, a1, 3
    add     t0, t0, a1
    slli    t1, t0, 8
    slli    t0, t0, 2
    sub     t1, t1, t0
    add     t1, t1, a1
    srli    t1, t1, 15
    li      a0, 20922
    sub     a0, a0, t1         # B - floor(C * u2 / 2^15)
    jal     ra, .Lmulq_start

    li      t0, 51421
    sub     a0, t0, a0         # A - floor(t * u2 / 2^15)
    slli    a0, a0, 5          # u*t = x * (t << 5)
    mv      a1, a3
    mv      ra, a2
    j       .Lmulq_start
.size quiz_sinq, .-quiz_sinq
