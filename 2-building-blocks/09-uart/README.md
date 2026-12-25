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

The last message, about a glitch, has the same cause. A receiver that looks this early is
still inside the glitch, and takes it for a start bit.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `uart_echo` | 62 | 71 | 0 | 0 | +5.36 ns | 216 MHz | passed |
<!-- results:end -->

### Talk to a board

You need a program that opens a serial port. On Windows, [PuTTY](https://www.chiark.greenend.org.uk/~sgtatham/putty/) is free:

1. Connect the board, load the bitstream, and open **Device Manager** → **Ports (COM & LPT)**. Note the number of the *USB Serial Port*, such as `COM5`.
2. In PuTTY, choose **Serial**, type that port under *Serial line* and `115200` under *Speed*.
3. Under **Connection** → **Serial**, check 8 data bits, 1 stop bit and no parity, and set *Flow control* to **None**. Then click **Open**.
4. Type `Hello`. You should see `hELLO`. PuTTY itself shows nothing that you type, so every letter on the screen came from the FPGA.

On Linux, try `screen /dev/ttyUSB1 115200`; the number may differ. These steps have not been tried with a real board.

### A limit of this design

`uart_tx` needs one clock cycle between two bytes, so it takes 8,681 cycles per byte. A sender that never pauses needs only
8,680. The echo therefore falls behind by one cycle per byte, and after about 8,680 bytes without a pause one byte is lost. Nobody
types like that, but a long paste could do it. A bigger buffer only delays the loss, so exercise 3 removes the cause.

## Try it yourself

1. Send `HI` and a new line whenever `btnU` is released. (`btnC` is the reset, so nothing works while it is pressed.) Add
   `common/rtl/debouncer.v` with **Add Sources**, and copy the line for `btnU` from the [full pin list](../../common/constraints/basys3_all_pins.xdc).
2. Add a parity bit to both modules, and a test that flips a bit on the way.
3. Let `uart_tx` accept the next byte in the *last* cycle of the stop bit, so that no cycle is lost. First change
   `uart_tx_tb` so that it offers the next byte in that cycle, and watch it fail.
4. How far off can the sender's speed be? Change the numbers in the test until it fails, then
   explain the result with a calculation.

> `uart_rx.v` and `uart_tx.v` are in `common/rtl`, and later lessons use them too. For exercises 2 and 3, change them, try it, and then undo it with
> `git restore common/rtl` in the main folder.

**Next:** [10 · FIFO](../10-fifo-and-coverage)
