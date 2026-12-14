// SPDX-License-Identifier: MIT
// quiz-enc: write the instruction builders of Problem A of the quiz here, in RV32I
// assembly. The contracts are in quiz-enc.h; the checks in main.c say what each
// routine must return, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); the arguments are in a0, a1, ... and the word comes back in a0; s0 to
// s11 and sp must come back as they were; a routine may call another one of this file.

    .text

    .globl quiz_mk_i
    .type quiz_mk_i, @function
quiz_mk_i:
    slli    a1, a1, 12
    slli    a2, a2, 7
    slli    a3, a3, 15
    slli    a4, a4, 20

    or      a0, a0, a1
    or      a0, a0, a2
    or      a0, a0, a3
    or      a0, a0, a4
    ret
    .size quiz_mk_i, .-quiz_mk_i


    .globl quiz_mk_s
    .type quiz_mk_s, @function
quiz_mk_s:
    # imm[4:0] -> w[11:7]
    andi    t0, a3, 31
    slli    t0, t0, 7

    # imm[11:5] -> w[31:25]
    srli    t1, a3, 5
    slli    t1, t1, 25

    slli    a0, a0, 12
    slli    a1, a1, 15
    slli    a2, a2, 20

    or      a0, a0, a1
    or      a0, a0, a2
    or      a0, a0, t0
    or      a0, a0, t1
    ori     a0, a0, 0x23
    ret
    .size quiz_mk_s, .-quiz_mk_s


    .globl quiz_mk_b
    .type quiz_mk_b, @function
quiz_mk_b:
    # Place off[10:5] and the sign of the signed 13-bit offset.
    andi    t0, a3, 0x7e0
    slli    t0, t0, 20
    bgez    a3, 1f
    lui     t1, 0x80000
    or      t0, t0, t1
1:
    # Pack off[4:1] and off[11] together before shifting to w[11:7].
    andi    t1, a3, 30
    srli    t2, a3, 11
    andi    t2, t2, 1
    or      t1, t1, t2
    slli    t1, t1, 7

    slli    a0, a0, 12
    slli    a1, a1, 15
    slli    a2, a2, 20
    or      a0, a0, a1
    or      a0, a0, a2
    or      a0, a0, t0
    or      a0, a0, t1
    ori     a0, a0, 0x63
    ret
    .size quiz_mk_b, .-quiz_mk_b


    .globl quiz_mk_j
    .type quiz_mk_j, @function
quiz_mk_j:
    # off[20] is sign-extended to bit 31, and off[19:12] stays in place.
    lui     t0, 0x800ff
    and     t0, t0, a1

    # Pack off[10:1] and off[11] together into w[30:20].
    andi    t1, a1, 2046
    srli    t2, a1, 11
    andi    t2, t2, 1
    or      t1, t1, t2
    slli    t1, t1, 20

    slli    a0, a0, 7
    or      a0, a0, t0
    or      a0, a0, t1
    ori     a0, a0, 0x6f
    ret
    .size quiz_mk_j, .-quiz_mk_j


    .globl quiz_mk_u
    .type quiz_mk_u, @function
quiz_mk_u:
    slli    a1, a1, 7
    slli    a2, a2, 12

    or      a0, a0, a1
    or      a0, a0, a2
    ret
    .size quiz_mk_u, .-quiz_mk_u
