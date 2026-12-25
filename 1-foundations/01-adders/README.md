# 01 · Adders

Build an adder from single gates, then let Vivado build one from a `+`, and measure which is
better. You will learn how small modules make big ones, and why writing *what* you want often
beats writing *how*.

**Before this:** [00 · Switches to LEDs](../00-switches-to-leds)

## The idea

Adding in binary works as on paper: go from right to left, and carry when a column is full.
One column adds three bits (one from each number, and the carry from the right). That is a
**full adder**.

| a | b | carry_in | total | carry_out | sum |
|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 | 0 |
| 1 | 0 | 0 | 1 | 0 | 1 |
| 1 | 1 | 0 | 2 | 1 | 0 |
| 1 | 1 | 1 | 3 | 1 | 1 |

Chain eight of them, each passing its carry to the next, and you have an 8-bit
**ripple-carry adder**:

```mermaid
flowchart RL
    c0[0] --> f0[bit 0] -->|carry| f1[bit 1] -->|carry| f2[...] -->|carry| f7[bit 7] --> co[carry out]
```

The last sum bit has to wait for the carry to ripple through all the others.

## The design

| File | What it shows |
|---|---|
| [`full_adder.v`](rtl/full_adder.v) | Logic written as gates |
| [`ripple_adder.v`](rtl/ripple_adder.v) | A `parameter` for the width, and a `generate` loop that places one full adder per bit |
| [`plus_adder.v`](rtl/plus_adder.v) | The same behaviour in one line |
| [`adder_board.v`](rtl/adder_board.v) | Both adders on the switches; `led[15]` lights if they ever disagree |

A `generate` loop is not a loop that runs. It is a stamp: Vivado uses it eight times while
building the circuit.

## Simulate

![Full adder waveform](images/full-adder.svg)

Open [`vivado/01-adders.xpr`](vivado) and run the simulation. `full_adder_tb` tries all eight
input combinations. To run the second test, right-click `adders_tb` in *Simulation Sources* →
**Set as Top**, and simulate again. It tries all 131,072 combinations of two 8-bit numbers and a carry,
and checks that the switches and LEDs of `adder_board` are wired correctly.

**Find the bug:** make `sim_bug` active. The test names the input combinations that fail.

<details><summary>Hint</summary>

Only one combination fails. `1 + 1 + 1` is right, so compare the other two that have a carry
coming in: `1 + 0 + 1` and `0 + 1 + 1`.
</details>

<details><summary>Answer</summary>

The gate that passes the carry on uses `a` instead of `a_xor_b`. When `b` and `carry_in` are 1
but `a` is 0, the carry is lost.
</details>

## Compare

In the **Design Runs** tab at the bottom there are extra runs for two 32-bit versions,
`ripple_adder_timed` and `plus_adder_timed`. Each puts registers before and after the adder,
because Vivado measures speed from register to register. Both are asked to run at 200 MHz.

Right-click `impl_ripple_adder_timed` → **Launch Runs**. Vivado does its synthesis first. When it is
finished, right-click the run → **Open Run** to look inside. Then do the same with
`impl_plus_adder_timed`, and compare:

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `adder_board` | 20 | 0 | 0 | 0 | – | – | passed |
| `ripple_adder_timed` | 85 | 98 | 0 | 0 | -0.55 ns | 180 MHz | **failed** |
| `plus_adder_timed` | 32 | 97 | 0 | 0 | +2.19 ns | 356 MHz | passed |
<!-- results:end -->

*Setup slack* is the time left over before the next clock tick, and negative means too slow.
[Lesson 03](../03-registers-and-clock-enables) explains registers, clocks and slack properly.

The `+` wins on both size and speed, and the ripple version misses the 200 MHz goal, so its checks fail. Every slice in the chip contains a ready-made carry chain,
**CARRY4**, much faster than carries that travel through ordinary logic and wiring. Vivado
uses it when it sees `+`. When you spell out the gates, it does not recognise an adder.

To see it, choose **Schematic** in each of the two runs: one is a ladder of LUTs, the
other a neat column of `CARRY4` blocks.

> **Rule of thumb:** describe arithmetic with arithmetic. Write gates to learn, not to build.

## Try it yourself

1. Change the default of `WIDTH` to 64 in both timed versions. Which one slows down more?
2. Make a subtractor from `ripple_adder` without changing it. Hint: `a - b` equals `a + ~b + 1`.
3. Remove the carry input from `plus_adder` in the board design. Does the LUT count change?

**Next:** [02 · Calculator ALU](../02-calculator-alu)
