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
| [`chaser_board.v`](rtl/chaser_board.v) | Connects them. `sw[0]` pauses, `sw[1]` slows it down, `btnC` starts again |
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

## Find a bug in the waveform window

The test says *that* something is wrong, and at which step. The waveforms say *why*. Try it on this
bug, with `sim_bug` active and the simulation open:

1. **Look inside the design.** At first you only see the signals of the testbench. In the **Scope**
   window, click `dut`. The **Objects** window now lists what is inside. Right-click `going_left` →
   **Add to Wave Window**.
2. **Make the numbers readable.** Vivado shows groups of wires in hexadecimal. Right-click a
   signal → **Radix** to change that: *Binary* suits `led`, and *Signed Decimal* suits `position`.
3. **Find the first moment that is wrong.** Not the last one, and not the most dramatic one: later
   mistakes are often only the result of the first. Click **Zoom Fit**, then `led`, and use **Next
   Transition** to jump from change to change. At 495 ns the light disappears.
4. **Put a marker there.** Click on that moment and then **Add Marker**. A marker stays where it is
   while you zoom and move the cursor.
5. **Look just *before* the edge.** A register uses the values from before the clock edge. So look at
   `led`, `step` and `going_left` a little to the left of the marker. Which of them does not have the
   value you expected? Then look in the code for the line that sets it.
6. **Change the code and simulate again.** Save the file and click **Relaunch Simulation** (the arrow
   that goes round in a circle). Your signals and markers stay in the window.

When you have a good set of signals, keep it: **File** → **Simulation Waveform** → **Save
Configuration**. Vivado offers to add the file to the project. Say yes, and the signals are there
again next time.

> **From the wrong output, go back.** Which signal made it wrong? Was that one right? If not, what made
> *that* one wrong? A few steps like this find most bugs, and much faster than guessing.

The project records every signal from the start. In a new project of your own Vivado records only those
in the waveform window, so a signal that you add later stays empty until you relaunch.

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

### One path, line by line

In the timing summary, open **Intra-Clock Paths** → **clk** → **Setup** and double-click the first path.
It looks long, but it is only a race between two times. This **example** is from one real build of
`chaser_board`. Yours may take another path. All times are in nanoseconds.

The path starts at bit 9 of the counter in `tick_generator`. The counter must know when it has reached
its last value, and then set bit 20, like all the others, back to 0.

| When does the data arrive? | Delay | Total |
|---|---:|---:|
| **Launch edge**: the clock rises at the pin | | 0.000 |
| **Clock delay**: through the pin and across the chip to bit 9 | 5.146 | 5.146 |
| **Data path**: bit 9 answers the clock (`FDRE`, a flip-flop) | 0.456 | 5.602 |
| wire (`net`) | 0.807 | 6.410 |
| first LUT | 0.124 | 6.534 |
| wire | 0.803 | 7.337 |
| second LUT | 0.124 | 7.461 |
| wire, to bit 20 | 0.707 | 8.168 |
| **Arrival time** | | **8.168** |

| When must it be there? | Delay | Total |
|---|---:|---:|
| **Next edge**: one period later | | 10.000 |
| **Clock delay** to bit 20 | 4.852 | 14.852 |
| **Clock pessimism**: see below | +0.274 | 15.126 |
| **Uncertainty**: a real clock is never perfectly regular | -0.035 | 15.091 |
| **Setup time**: the flip-flop needs its input a little *before* the edge | -0.429 | 14.662 |
| **Required time** | | **14.662** |

Required minus arrival is the slack: 14.662 - 8.168 = 6.494 ns. (Vivado rounds each line, so the last
digit can be off by one.)

- The clock needs 5 ns to reach a flip-flop, but this happens on both sides and almost cancels. What
  counts is the difference, the **skew**.
- To be safe, Vivado uses the slowest clock for the start and the fastest for the end. But part of the
  way is the same wire, and one wire cannot be slow and fast at once. *Pessimism* gives that part back.
- The two LUTs take 0.248 ns, and the three wires 2.317 ns. That is normal in an FPGA. A slow
  path often needs parts that are closer together, not less logic.

**Hold** asks the opposite question about the *same* edge: does the old value stay long enough for the
next flip-flop to read it? New data must not race through before that. The period is not in this sum,
so a slower clock does not help. Vivado repairs hold by itself, by making wires longer.

### The good-looking report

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
