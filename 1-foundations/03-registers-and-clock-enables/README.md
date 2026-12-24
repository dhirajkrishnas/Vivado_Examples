# 03 · Registers and clock enables

A light runs back and forth across the LEDs. So far every circuit forgot its inputs at once.
Now you will use **registers**, which remember, and a **clock**, which says when. You will also
read your first timing report, and see why slowing down a clock the obvious way is a trap.

**Before this:** [02 · Calculator ALU](../02-calculator-alu)

## The idea

A register copies its input to its output at one moment only: when the clock goes from 0 to 1.
Between those moments it holds still.

```verilog
always @(posedge clk) begin
    if (step) led <= led << 1;
end
```

Use `<=` in clocked blocks. All the registers in the chip then change *together*, each using the
values from just before the edge.

The Basys 3 clock ticks 100 million times a second, far too fast to watch. The tempting fix is
to divide it: toggle a register every so often and use that as a second clock. **Don't.** Keep
one clock everywhere and add a signal, a **clock enable**, that says in *which* cycles to move:

![Chaser waveform](images/chaser.svg)

## The design

| File | What it does |
|---|---|
| [`tick_generator.v`](../../common/rtl/tick_generator.v) | Pulses `tick` for one cycle in every `PERIOD`. You will use it in almost every lesson. |
| [`led_chaser.v`](rtl/led_chaser.v) | Moves the light when `step` is 1 |
| [`chaser_board.v`](rtl/chaser_board.v) | Connects them; the switches pause it or slow it down |
| [`chaser_divided_clock.v`](rtl/chaser_divided_clock.v) | **How not to do it** |

The button and switches pass through a `synchronizer` first. [Lesson 04](../04-buttons-and-debouncing)
explains why.

## Simulate

Open [`vivado/03-registers-and-clock-enables.xpr`](vivado). There are three testbenches; use
**Set as Top** to choose one.

On the board a step takes 2,500,000 cycles, which would take ages to simulate. So the
period is a `parameter`, and [`chaser_board_tb`](tb/chaser_board_tb.v) sets it to 8. Remember this trick.

**Find the bug:** make `sim_bug` active. At which step does the light go wrong?

<details><summary>Answer</summary>

It turns round when it *is* at LED 15 instead of when it is *about to arrive*. A register shows a
decision one step later, so by then the light has been shifted out and is gone.
</details>

## Build, and read the timing report

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `chaser_board` | 20 | 48 | 0 | 0 | +6.49 ns | 285 MHz | passed |
| `chaser_divided_clock` | 17 | 39 | 0 | 0 | +6.59 ns | 293 MHz | **failed** |
<!-- results:end -->

Open the implemented design of `impl_1` and choose **Report Timing Summary**.

- **Setup slack** (WNS) is the time left over on the slowest path. The clock gives every signal
  10 ns to get from one register to the next. If the slowest needs 6 ns, the slack is 4 ns.
- **Hold slack** (WHS) must also be positive. It guards against signals that arrive too *early*.

Now run `impl_chaser_divided_clock`. Its slack looks fine too, yet the checks fail with
`TIMING-17`: *non-clocked sequential cell*. Vivado was never told that `slow_clk` is a clock, so
it did not check the light's registers at all. A good number that covers half the design is worse
than a bad one, because it looks like success.

> **Rule for the whole course:** one clock, and clock enables for anything slower.

## Try it yourself

1. Make two lights run towards each other.
2. Let the switches choose between four speeds.
3. In the timing summary, open the slowest path. How much of the delay is logic, and how much is
   wiring (*net delay*)?

**Next:** [04 · Buttons and debouncing](../04-buttons-and-debouncing)
