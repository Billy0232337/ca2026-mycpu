// SPDX-License-Identifier: MIT
// quiz-nn: write the routines of Problem E of the quiz here, in RV32I assembly.
// The contracts are in quiz-nn.h; the checks in main.c say what each routine
// must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// quiz_states (the array of states) is defined by main.c: use
// lui/addi with %hi(quiz_states) and %lo(quiz_states). The tables of the network
// come in through the pointer in a1 of quiz_net.

    .text

    .globl quiz_rank
    .type quiz_rank, @function
quiz_rank:
    # 1197 = (64 - 1) * (16 + 2 + 1)
    slli    t0, a0, 6
    sub     t0, t0, a0

    # t0 = 63 * p
    slli    t1, t0, 4
    slli    t2, t0, 1
    add     t1, t1, t2
    add     t0, t1, t0

    add     a0, t0, a1
    ret
    .size quiz_rank, .-quiz_rank


    .globl quiz_slot
    .type quiz_slot, @function
quiz_slot:
    slli    t0, a0, 7
    slli    t1, a0, 1
    add     t0, t0, t1

    lui     a0, %hi(quiz_states)
    addi    a0, a0, %lo(quiz_states)
    add     a0, a0, t0
    ret
    .size quiz_slot, .-quiz_slot


    .globl quiz_state_copy
    .type quiz_state_copy, @function
quiz_state_copy:
    beq     a0, a1, .Lcopy_done

    lui     t0, %hi(quiz_states)
    addi    t0, t0, %lo(quiz_states)

    # Destination address
    slli    t1, a0, 7
    slli    a0, a0, 1
    add     a0, a0, t1
    add     a0, a0, t0

    # Source address
    slli    t1, a1, 7
    slli    a1, a1, 1
    add     a1, a1, t1
    add     a1, a1, t0

    # Even indices guarantee word alignment. Copy eight 16-byte blocks.
    .irp offset, 0, 16, 32, 48, 64, 80, 96, 112
    lw      t1, \offset(a1)
    lw      t2, \offset+4(a1)
    lw      t3, \offset+8(a1)
    lw      t4, \offset+12(a1)
    sw      t1, \offset(a0)
    sw      t2, \offset+4(a0)
    sw      t3, \offset+8(a0)
    sw      t4, \offset+12(a0)
    .endr

    # Remaining two bytes
    lhu     t1, 128(a1)
    sh      t1, 128(a0)

.Lcopy_done:
    ret
    .size quiz_state_copy, .-quiz_state_copy


    .globl quiz_mul16
    .type quiz_mul16, @function
quiz_mul16:
    li      t0, 0
    bgez    a1, .Lmul16_start
    neg     a0, a0
    neg     a1, a1

.Lmul16_start:
    # Test each bit in the sign position. Skip all remaining groups
    # once the multiplier has no more set bits.
    andi    t1, a1, 1
    beqz    t1, 1f
    mv      t0, a0
1:
    .irp bit, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11
    .if (\bit % 3) == 0
    srli    t1, a1, \bit
    beqz    t1, .Lmul16_done
    .endif
    slli    t1, a1, (31 - \bit)
    bgez    t1, 1f
    slli    t1, a0, \bit
    add     t0, t0, t1
1:
    .endr

    # Only magnitude 4096 can have bit 12 set.
    srli    t1, a1, 12
    beqz    t1, .Lmul16_done
    slli    a0, a0, 12
    ret
.Lmul16_done:
    mv      a0, t0
    ret
    .size quiz_mul16, .-quiz_mul16


    .globl quiz_net
    .type quiz_net, @function
quiz_net:
    addi    sp, sp, -32
    sw      ra, 28(sp)
    sw      s0, 24(sp)
    sw      s1, 20(sp)
    sw      s2, 16(sp)
    sw      s3, 12(sp)
    sw      s4, 8(sp)
    sw      s5, 4(sp)

    mv      s0, a0              # Input u
    mv      s1, a1              # Parameters
    addi    s2, a1, 50          # TAB base
    addi    s3, a1, 16          # End of W

    lh      s4, 48(s1)          # B2
    slli    s4, s4, 12          # acc = B2 << 12

.Lnet_loop:
    # z = ((W[j] * u) >> 12) + B[j]
    lh      a0, 0(s1)
    mv      a1, s0
    call    quiz_mul16

    srai    a0, a0, 12
    lh      t0, 16(s1)
    add     a0, a0, t0

    # t = clamp(z + 16384, 0, 32767)
    li      t0, 16384
    add     a0, a0, t0
    bgez    a0, .Lnet_upper

    li      a0, 0

.Lnet_upper:
    li      t0, 32767
    ble     a0, t0, .Lnet_index
    mv      a0, t0

.Lnet_index:
    # i = t >> 10, f = t & 1023
    andi    a1, a0, 1023
    srli    t0, a0, 10
    slli    t0, t0, 1
    add     t0, s2, t0

    # Linear interpolation
    lh      s5, 0(t0)
    lh      a0, 2(t0)
    sub     a0, a0, s5
    call    quiz_mul16

    srai    a0, a0, 10
    add     a1, a0, s5

    # acc += V[j] * activation
    lh      a0, 32(s1)
    call    quiz_mul16
    add     s4, s4, a0

    addi    s1, s1, 2
    bne     s1, s3, .Lnet_loop

    # Return Q4.12 output
    srai    a0, s4, 12

    lw      s5, 4(sp)
    lw      s4, 8(sp)
    lw      s3, 12(sp)
    lw      s2, 16(sp)
    lw      s1, 20(sp)
    lw      s0, 24(sp)
    lw      ra, 28(sp)
    addi    sp, sp, 32
    ret
    .size quiz_net, .-quiz_net


    .globl quiz_dfs
    .type quiz_dfs, @function
quiz_dfs:
    beqz    a0, .Ldfs_base

    addi    sp, sp, -16
    sw      ra, 12(sp)

    xor     t0, a0, a1
    sw      t0, 8(sp)

    addi    a0, a0, -1
    jal     ra, quiz_dfs

    lw      t0, 8(sp)
    add     a0, a0, t0

    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret

.Ldfs_base:
    mv      a0, a1
    ret
    .size quiz_dfs, .-quiz_dfs
