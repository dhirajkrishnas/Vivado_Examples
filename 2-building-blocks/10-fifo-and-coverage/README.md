# 10 · FIFO, assertions and coverage

A FIFO is a queue: first in, first out. It sits wherever one side is faster than the other for a while. It
is also small enough to verify *properly*, so this lesson moves to SystemVerilog and to three
ideas that verification engineers use every day.

**Before this:** [09 · UART](../09-uart)

## The idea

A memory, a write pointer and a read pointer. When the pointers are equal the FIFO is empty. But
when it is completely full, the write pointer has gone all the way round and they are equal *again*. The usual solution is one
**extra bit** on each pointer, which counts laps:

| Addresses | Lap bits | Meaning |
|---|---|---|
| equal | equal | empty |
| equal | different | full |

![Filling the FIFO](images/full.svg)

The design is in [`sync_fifo.sv`](../../common/rtl/sync_fifo.sv). It uses the valid/ready handshake
from lesson 09 on both sides.

## Three ways to check it

**1. A scoreboard.** [`fifo_tb`](tb/fifo_tb.sv) runs a SystemVerilog queue beside the design and compares them in
every cycle. It works in phases (mostly writing, mostly reading, both at once), because evenly random
traffic would keep the FIFO half full and never reach the edges.

**2. Assertions.** [`fifo_checker.svh`](tb/fifo_checker.svh) states rules that must hold in every
cycle, such as "an offered word stays until somebody takes it":

```systemverilog
offer_is_kept: assert property (@(posedge clk) disable iff (rst)
    out_valid && !out_ready |=> out_valid && $stable(out_data)) else $error("withdrew an offered word");
```

A `bind` line attaches them to every FIFO in the simulation, without touching the design.

**3. Functional coverage.** A test that passes only says something about what it *tried*.
[`fifo_coverage_tb`](tb/fifo_coverage_tb.sv) lists 20 situations (each fill level, with and
without reading and writing) and runs until it has seen them all:

```text
  functional coverage 100.0% after 231 cycles
PASS: fifo_coverage_tb
```

## Simulate

Open [`vivado/10-fifo-and-coverage.xpr`](vivado). Run `fifo_tb`, then set `fifo_coverage_tb` as top.

> **Vivado 2026.1 and later:** according to AMD's UG973, the free BASIC tier does not include the coverage report
> tool. This test asks for its coverage inside the simulation instead. It has only been tried with 2025.2.

**Find the bug:** make `sim_bug` active. The idea behind the bug is reasonable, which is why it is dangerous.

<details><summary>Answer</summary>

It accepts a word while full if somebody is reading in the same cycle. The counting works out, but
`in_ready` now depends on `out_ready` in the same cycle. The documented rule is "0 when full", and the
model holds the design to it. In a chain of such FIFOs, that path would also grow longer with
every one, until timing fails.
</details>

## Measure

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `fifo_16` | 23 | 10 | 0 | 0 | +1.64 ns | 298 MHz | passed |
| `fifo_1024` | 282 | 22 | 0 | 0 | +0.17 ns | 207 MHz | passed |
<!-- results:end -->

Both use LUT RAM, because the oldest word must be visible without waiting for a clock edge. For the
large one that gets expensive: remember the table in [lesson 08](../08-memories).

## Try it yourself

1. Put a 16-byte FIFO into the UART echo of lesson 09 in place of the one-byte buffer.
2. Add an `almost_full` output, with an assertion and a coverage bin for it.
3. Build a FIFO on block RAM. What has to change on the read side?

**Next:** [11 · VGA](../11-vga)
