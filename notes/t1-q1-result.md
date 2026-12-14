# T1 Q1: UART Console Measurement

## Prediction commits

- Initial prediction: 516c4bbed2
- HEAD of the second measurement: c8222ffa99c8

## Commands

```bash
make -C software strings CONSOLE_UART=1 BUILD=../build/uart

make -C 1-single-cycle verilator UART_DIVIDER=17 BOOTCAMP_NOTEBOOKS=skip

make -C 1-single-cycle sim UART_DIVIDER=17 \
  ELF=../build/uart/sw/mycpu/rv32i/strings.elf \
  BOOTCAMP_NOTEBOOKS=skip

make -C 1-single-cycle verilator UART_DIVIDER=34 BOOTCAMP_NOTEBOOKS=skip

make -C 1-single-cycle sim UART_DIVIDER=34 \
  ELF=../build/uart/sw/mycpu/rv32i/strings.elf \
  BOOTCAMP_NOTEBOOKS=skip
```

## Measurement results

| Console | Cycles | Instret | Stall cycles |
|---|---:|---:|---:|
| SimCtrl PUTC | 33624 | 33624 | 0 |
| UART divider 17 | 58374 | 58374 | 0 |
| UART divider 34 | 92247 | 92247 | 0 |

## Prediction comparison

The first prediction was correct. The CPU experienced zero hardware stall cycles, and cycles remained equal to instret.

For the second divider, I predicted 83124 cycles and retired instructions. The actual result was 92247, which was 9123 higher than predicted. The prediction error was approximately 9.89% relative to the actual result.

The simplified prediction assumed that the additional UART overhead was proportional to the divider. However, CPU execution and UART transmission can overlap. A slower transmitter can cause the transmit FIFO to remain full for longer periods, resulting in more software polling instructions.

Although the execution cost increased, every cycle still retired an instruction. Therefore, the additional cost came from software execution rather than hardware stalls.

## Writing TXDATA without polling

If the program writes directly to TXDATA without checking STATUS, a write may arrive while the transmit FIFO is full.

In this case, the UART holds the request until space becomes available. The CPU must wait for the memory response before completing the instruction.

Removing the polling loop would reduce the number of retired instructions, but hardware waiting cycles could appear. Consequently, cycles would become greater than instret.

Exercises 1.6 and 1.7 are important because they control memory response handling and data bus routing. Exercise 1.10 ensures that a retire record is produced only when an instruction completes.