# 05 · Stopwatch

A stopwatch that counts hundredths of a second on the seven-segment display. You will combine
the blocks from the last lessons into one design, and light four digits with wires for only one.

**Before this:** [04 · Buttons and debouncing](../04-buttons-and-debouncing)

## The idea

Each digit has seven segments, but all four digits share the same seven wires. Only the four
**digit enables** are separate. So the design shows one digit at a time and moves on every
millisecond. That repeats 250 times a second, and your eye sees four steady digits.

![Display multiplexing](images/digits.svg)

Everything is **active low**: a 0 lights a segment, and a 0 in `an` selects a digit. In the
picture, `an=1011` selects the third digit from the right and `dp` is low there: that is the decimal point.

## The design

`btnU` starts and stops the watch. `btnC` sets it back to zero.

```mermaid
flowchart LR
    btn[btnU] --> deb[debouncer] --> run[running?] --> cnt
    tick[tick every 10 ms] --> cnt[bcd_counter] --> hex[4 x hex_to_seven_segment] --> drv[seven_segment_driver] --> disp[display]
```

[`bcd_counter.v`](rtl/bcd_counter.v) counts in decimal, digit by digit. With a normal binary
counter you would have to divide by 10 to get the digits, and division is large and slow in
hardware. Choosing the right way to *store* a number can make a hard problem disappear.

It is also written in the two parts that you will see in most good designs:

```verilog
always @(*)            // what comes next?   plain logic, uses =
always @(posedge clk)  // remember it.       registers,   uses <=
```

## Simulate

Open [`vivado/05-stopwatch-display.xpr`](vivado). The first run uses `bcd_counter_tb`, which counts
from 0000 to 9999 and over the top. Then right-click `stopwatch_tb` in *Simulation Sources* → **Set as
Top**, and simulate again.

[`stopwatch_tb`](tb/stopwatch_tb.v) does what your eye does: it watches `an` and `seg` and turns the
patterns back into numbers. It tests the design through its *pins*, so it would still work if you
rewrote everything inside.

```text
  ran for 1.23 s of stopwatch time, display shows 01.23
PASS: stopwatch_tb
```

**Find the bug:** make `sim_bug` active. After how many steps does the first error appear?

<details><summary>Answer</summary>

A digit must move on only when *all* the digits to its right are 9. The bug looks only at the
digit directly to its right. Up to 90 there is no difference, so a short test would pass.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `stopwatch` | 69 | 96 | 0 | 0 | +5.22 ns | 209 MHz | passed |
<!-- results:end -->

Open **Report Utilization** → *Hierarchy* to see which module uses what.

## Try it yourself

1. Add a lap button that freezes the display while the counter keeps going.
2. Show minutes and seconds instead (`59.59` is followed by `00.00`).
3. Switch off leading zeros, so that 1.23 seconds shows ` 1.23`.

**Next:** [06 · Combination lock](../06-combination-lock)
