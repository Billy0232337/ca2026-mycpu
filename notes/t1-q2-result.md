# T1 Q2: Smaller RAM Measurement

## Assigned Parameter

RAM_BYTES = 65536 (64 KiB)

Prediction commit: 516c4bbed2

Measurement HEAD: 08fbcba6aedd

## Prediction and Measurement

| Item | Prediction | Actual |
|---|---|---|
| Execution result | BadAddress | BadAddress |
| Harness exit code | 69 | 69 |
| Fault PC | 0x80000194 | 0x80000194 |
| Fault address | 0x803ffff4 | 0x803ffff4 (derived) |

## Experiment 1: Original ELF on Smaller RAM

Commands:

```bash
make -C 1-single-cycle verilator \
  RAM_BYTES=65536 BOOTCAMP_NOTEBOOKS=skip

make -C 1-single-cycle sim \
  RAM_BYTES=65536 \
  ELF=../build/sw/mycpu/rv32i/quicksort.elf \
  SIM_ARGS="+retire-log=$HOME/Desktop/ca2026-logs/t1/questions/q2-retire.log" \
  BOOTCAMP_NOTEBOOKS=skip
```

Actual output:

```text
sim: halted: cause=5 (bad-address) pc=0x80000194 cycles=820 instret=819
```

The simulator returned exit code 69, while the outer make command returned 2.

## Retire Log Analysis

The final instruction records were:

```text
pc=80000190 inst=fe010113 next=80000194 rd=2 val=803fffe0 mem=- csr=- trap=- halt=0 mip=-
pc=80000194 inst=00912a23 next=80000194 rd=0 val=00000000 mem=- csr=- trap=- halt=5 mip=-
idle 1
end cycles=820 instret=819 halt=5
```

The original linker script initializes the stack pointer to 0x80400000.

At PC 0x80000190, the instruction `addi sp,sp,-32` allocates a 32-byte stack frame and changes sp to 0x803fffe0.

The following instruction, `sw s1,20(sp)`, attempts to access:

0x803fffe0 + 20 = 0x803ffff4

However, the valid hardware RAM range is 0x80000000 to 0x8000ffff.

The DataBus returns an error response for the invalid memory access. MemoryAccess reports the fault to the CPU, and the CPU selects HaltCause.BadAddress.

The faulting instruction does not perform a successful memory write, and its halt record contains `mem=-` and `halt=5`.

The simulator reports exit code 64 + 5 = 69.

The observed result agrees with the original prediction.

## Experiment 2: Software-Side Correction

No RTL changes were required.

I temporarily modified two settings in software/runtime/link.ld:

```diff
- RAM (rwx) : ORIGIN = 0x80000000, LENGTH = 4M
+ RAM (rwx) : ORIGIN = 0x80000000, LENGTH = 64K

- __heap_end = __stack_top - 64K;
+ __heap_end = __stack_top - 16K;
```

Reducing only the RAM length would leave no space below the reserved 64 KiB stack. Therefore, I also reduced the stack reservation to 16 KiB.

The initial linking attempt failed because I accidentally inserted an extra semicolon after the heap-end expression. Removing the extra semicolon resolved the syntax error.

I rebuilt quicksort in a separate build directory:

```bash
make -C software quicksort BUILD=../build/ram64k

riscv64-unknown-elf-objdump -t \
  build/ram64k/sw/mycpu/rv32i/quicksort.elf \
  | grep -E '__stack_top|__heap_end'
```

The new symbol addresses were:

- __stack_top = 0x80010000
- __heap_end = 0x8000c000

After building the ELF, I restored the original linker script to avoid affecting other programs and tasks.

The corrected ELF was executed using:

```bash
make -C 1-single-cycle sim \
  RAM_BYTES=65536 \
  ELF=../build/ram64k/sw/mycpu/rv32i/quicksort.elf \
  SIM_ARGS="+retire-log=$HOME/Desktop/ca2026-logs/t1/questions/q2-fixed-retire.log" \
  BOOTCAMP_NOTEBOOKS=skip
```

Actual output:

```text
n=200 min=-8376441 max=8366059
sorted=1 checksum=0xbbb77bac
cycles=31237 instret=31237
```

## Final Comparison

| Configuration | Cycles | Instret | Result |
|---|---:|---:|---|
| Original 4 MiB RAM | 31237 | 31237 | PASS |
| 64 KiB RAM, original ELF | 820 | 819 | BadAddress |
| 64 KiB RAM, corrected ELF | 31237 | 31237 | PASS |

## Conclusion

The original failure was caused by a mismatch between the software memory layout and the actual hardware RAM capacity.

After adjusting the linker configuration, quicksort completed successfully with the same output, checksum, cycle count, and retired instruction count as the original configuration.

This demonstrates that reducing RAM capacity does not necessarily reduce execution performance, provided that the program and its memory accesses fit within the available RAM.