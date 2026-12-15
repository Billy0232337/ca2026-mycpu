# T1 Q3: Counting Loops Measurement

## Assigned Parameters

- LOOPS = 2000
- LOOPS = 600
- Prediction commit: 516c4bbed2
- Measurement HEAD: a4cbfc31003b

## Commands

```bash
make -C software dhrystone LOOPS=2000 BUILD=../build/loops2000

make -C software dhrystone LOOPS=600 BUILD=../build/loops600

make -C 1-single-cycle verilator \
  RAM_BYTES=4194304 UART_DIVIDER=16 \
  BOOTCAMP_NOTEBOOKS=skip

make -C 1-single-cycle sim \
  RAM_BYTES=4194304 UART_DIVIDER=16 \
  ELF=../build/loops2000/sw/mycpu/rv32i/dhrystone.elf \
  BOOTCAMP_NOTEBOOKS=skip

make -C 1-single-cycle sim \
  RAM_BYTES=4194304 UART_DIVIDER=16 \
  ELF=../build/loops600/sw/mycpu/rv32i/dhrystone.elf \
  SIM_ARGS="+retire-log=$HOME/Desktop/ca2026-logs/t1/questions/q3-loops600-retire.log" \
  BOOTCAMP_NOTEBOOKS=skip
```

## Measurement Results

| Item | LOOPS = 2000 | LOOPS = 600 |
|---|---:|---:|
| Performance cycles | 978083 | 293483 |
| Performance instret | 978082 | 293482 |
| Cycles per loop | 489 | 489 |
| DMIPS/MHz*1000 | 1163 | 1163 |
| Total cycles | 1010815 | 325647 |
| Total instret | 1010815 | 325647 |
| Performance counter difference | 1 | 1 |
| Result | PASS | PASS |

## Loop Cost and Fixed Overhead

The execution cost is modeled as:

C(N) = kN + b

Using the two measured performance cycle counts:

k = (978083 - 293483) / (2000 - 600)

k = 489 cycles per loop

The fixed overhead is:

b = 293483 - 600 * 489

b = 83 cycles

Therefore, the fitted execution cost model is:

C(N) = 489N + 83

The measured results agree with the predicted linear relationship.

The actual average costs are 489.0415 cycles per loop for 2000 iterations and approximately 489.1383 cycles per loop for 600 iterations.

Both are displayed as 489 because the benchmark reports an integer result. As the number of loops increases, the fixed overhead is distributed across more iterations.

## Counter Analysis Using the Retire Log

The SimCtrl counter addresses are defined in software/runtime/include/mmio.h.

| Register | Address |
|---|---|
| CYCLE_LO | 0x10001008 |
| CYCLE_HI | 0x1000100c |
| INSTRET_LO | 0x10001010 |
| INSTRET_HI | 0x10001014 |

The runtime reads each 64-bit counter using a high-low-high sequence.

I extracted the following records from the LOOPS=600 retire log:

```text
11053:pc=80000044 inst=00052503 next=80000048 rd=10 val=00002b2b mem=r:10001008:4:00002b2b csr=- trap=- halt=0 mip=-
11093:pc=80000044 inst=00052503 next=80000048 rd=10 val=00002b53 mem=r:10001010:4:00002b53 csr=- trap=- halt=0 mip=-
304536:pc=80000044 inst=00052503 next=80000048 rd=10 val=0004a596 mem=r:10001008:4:0004a596 csr=- trap=- halt=0 mip=-
304575:pc=80000044 inst=00052503 next=80000048 rd=10 val=0004a5bd mem=r:10001010:4:0004a5bd csr=- trap=- halt=0 mip=-
```

The counter values are:

| Counter | Start | End | Difference |
|---|---:|---:|---:|
| CYCLE | 11051 | 304534 | 293483 |
| INSTRET | 11091 | 304573 | 293482 |

The measured counter differences exactly match the benchmark output.

At the beginning of the measurement, the distance between the CYCLE and INSTRET reads is:

11093 - 11053 = 40 instructions

At the end of the measurement, the distance is:

304575 - 304536 = 39 instructions

The two measurement intervals therefore differ by one instruction:

40 - 39 = 1

This explains why the performance cycle count is one greater than the performance retired instruction count.

The difference is caused by the measurement boundaries rather than a hardware stall.

## Conclusion

Both Dhrystone configurations passed successfully.

The measurements agree with the original predictions. The fitted loop cost is 489 cycles per iteration, with a fixed overhead of 83 cycles.

The total cycle and retired instruction counts are equal in both runs, confirming a whole-program CPI of 1.0.

The retire log also explains the one-instruction difference between the performance counters.