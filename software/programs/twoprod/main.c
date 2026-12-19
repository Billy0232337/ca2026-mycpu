// SPDX-License-Identifier: MIT

#include <stdio.h>

extern int q2_work(void);

__asm__(
    ".text\n"
    ".balign 4\n"
    ".globl q2_work\n"
    ".type q2_work, @function\n"
    "q2_work:\n"
    "    addi sp, sp, -16\n"
    "    sw s0, 12(sp)\n"
    "    li t0, 16\n"
    "    li t1, 7\n"
    "    nop\n"
    "    nop\n"
    ".globl q2_loop\n"
    "q2_loop:\n"
    "    addi t0, t0, -1\n"
    "    add a1, t1, t1\n"
    "    add a2, t1, t1\n"
    "    add s0, a1, a2\n"
    "    bne t0, zero, q2_loop\n"
    ".globl q2_done\n"
    "q2_done:\n"
    "    mv a0, s0\n"
    "    lw s0, 12(sp)\n"
    "    addi sp, sp, 16\n"
    "    ret\n"
    ".size q2_work, .-q2_work\n");

int main(void)
{
    int result = q2_work();
    printf("two producers: %s\n", result == 28 ? "PASS" : "FAIL");
    return result != 28;
}
