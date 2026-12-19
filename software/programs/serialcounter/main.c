// SPDX-License-Identifier: MIT

#include <stdio.h>

extern unsigned q3_work(void);

__asm__(
    ".text\n"
    ".option push\n"
    ".option arch, +zicsr\n"
    ".balign 4\n"
    ".globl q3_work\n"
    ".type q3_work, @function\n"
    "q3_work:\n"
    "    li t0, 16\n"
    "    nop\n"
    "    nop\n"
    ".globl q3_loop\n"
    "q3_loop:\n"
    "    addi t0, t0, -1\n"
    "    csrr a1, minstret\n"
    "    addi a2, a1, 1\n"
    "    bne t0, zero, q3_loop\n"
    ".globl q3_done\n"
    "q3_done:\n"
    "    mv a0, a2\n"
    "    ret\n"
    ".size q3_work, .-q3_work\n"
    ".option pop\n");

int main(void)
{
    unsigned result = q3_work();
    printf("serialization: %s\n", result != 0 ? "PASS" : "FAIL");
    return result == 0;
}
