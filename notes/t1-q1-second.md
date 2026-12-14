# T1 Q1: Second UART Divider Prediction

## First Measurement

- UART_DIVIDER = 17
- Cycles = 58374
- Instret = 58374
- Hardware stall cycles = 0
- Original SimCtrl console cycles = 33624

The first measurement agrees with my original prediction.

## Second Configuration

UART_DIVIDER = 34

## Prediction

- Cycles: approximately 83124
- Instret: approximately 83124
- Hardware stall cycles: 0
- CPI: 1.0

## Derivation

The additional execution cost measured with UART_DIVIDER = 17 is:

58374 - 33624 = 24750 cycles.

I chose a second divider of 34, which doubles the UART frame transmission time from 170 to 340 cycles.

Assuming that the additional execution cost scales approximately with the UART divider:

C(34) = 33624 + 24750 × (34 / 17)

C(34) = 83124

This is a simplified estimation. The actual result may differ because some UART software overhead is independent of the divider, and UART transmission can overlap with CPU execution.

Since uart_putc() checks TX_READY before writing to TXDATA, I still expect zero hardware stall cycles and equal cycle and retired instruction counts.

This prediction is recorded before running the second UART configuration.