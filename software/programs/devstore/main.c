// SPDX-License-Identifier: MIT

#include <stdint.h>
#include <stdio.h>
#include "mmio.h"

static volatile uint32_t ram_word;

__attribute__((noipa)) static void store_loop(volatile uint32_t *addr)
{
    uint32_t count = 16;
    uint32_t value = 0x41;

    __asm__ volatile(
        "1:\n"
        "addi %[n], %[n], -1\n"
        "sw %[val], 0(%[ptr])\n"
        "bne %[n], zero, 1b\n"
        : [n] "+&r"(count)
        : [val] "r"(value), [ptr] "r"(addr)
        : "memory");
}

int main(void)
{
    store_loop(&ram_word);

    if (ram_word != 0x41)
        return 1;

    store_loop((volatile uint32_t *) (SIMCTRL_BASE + SIMCTRL_PUTC));

    printf("\ndevice stores: PASS\n");

    return 0;
}
