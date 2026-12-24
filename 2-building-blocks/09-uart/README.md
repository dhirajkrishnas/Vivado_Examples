# 09 · UART

Your FPGA talks to your computer. Everything you type comes back with capitals and small
letters swapped. The UART is the simplest useful link there is, and it teaches what every link must solve:
two devices with two clocks agreeing on when to look.

**Before this:** [08 · Memories](../08-memories)

## The idea

One wire, resting at 1. Each byte is ten bits long, and at 115,200 baud each bit lasts 8.68 µs:

```text
 rest  start  b0  b1  b2  b3  b4  b5  b6  b7  stop  rest
  1      0    <------ lowest bit first ----->   1     1
```

There is no clock wire. The receiver waits for the falling edge of the start bit, waits **half a
bit** to reach its middle, and then looks once per bit:

![Receiving a byte](images/receive.svg)

Looking in the middle leaves the most room for error. The sender may be a few per cent too fast
or too slow, and by the last bit the receiver is still inside the right one.

## The design

| File | What it does |
|---|---|
| [`uart_tx.v`](../../common/rtl/uart_tx.v) | A 10-bit shift register and a timer |
| [`uart_rx.v`](../../common/rtl/uart_rx.v) | A four-state machine, with a check that the stop bit is there |
| [`uart_echo.v`](rtl/uart_echo.v) | Connects them. In ASCII, `A` and `a` differ in one bit, so swapping is one XOR |

`uart_tx` uses a **valid/ready handshake**: the sender raises `valid` when it has data, the
receiver raises `ready` when it can take it, and the byte moves in the cycle when both are 1. You will meet
exactly this again in FIFOs and in AXI.

## Simulate

Open [`vivado/09-uart.xpr`](vivado). Three tests: the transmitter, the receiver, and both together.

[`uart_rx_tb`](tb/uart_rx_tb.v) sends bytes at the right speed, 3% too fast and 3% too slow. It
also sends a glitch that is not a start bit, and a byte with its stop bit missing.

**Find the bug:** make `sim_bug` active. Which of the three speeds fail?

<details><summary>Answer</summary>

The receiver looks near the *start* of each bit instead of the middle. With a perfect clock that works. With a
sender that is 3% slow, it falls behind by a third of a bit at the end and reads the bit before. This is the kind of
bug that works on your desk and fails at the customer's.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `uart_echo` | 62 | 71 | 0 | 0 | +5.36 ns | 216 MHz | passed |
<!-- results:end -->

On a board you would open the USB serial port in a terminal program at 115200 baud, 8 data
bits, no parity, 1 stop bit.

## Try it yourself

1. Send `HI` and a new line whenever `btnC` is released.
2. Add a parity bit to both modules, and a test that flips a bit on the way.
3. How far off can the sender's speed be? Change the numbers in the test until it fails, then
   explain the result with a calculation.

**Next:** [10 · FIFO](../10-fifo-and-coverage)
