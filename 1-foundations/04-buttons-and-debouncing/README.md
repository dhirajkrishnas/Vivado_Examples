# 04 · Buttons and debouncing

Counting button presses sounds easy. Do it the simple way and one press counts as four. You
will learn how to bring signals safely into a chip from outside, a skill you need in every
real design.

**Before this:** [03 · Registers and clock enables](../03-registers-and-clock-enables)

## Three problems, three small circuits

**1. The button does not know about your clock.** If it changes at the very moment a register
samples it, the register can hover between 0 and 1 for a while. This is **metastability**. You
cannot prevent it, but you can wait it out: use two registers in a row, so the first has a whole
clock period to settle. That is the [`synchronizer`](../../common/rtl/synchronizer.v). Its
`ASYNC_REG` attribute asks Vivado to place the two next to each other.

Simulation does not show metastability. That is why this is a rule and not something you find by testing.

**2. The contacts bounce.** Metal springs, so a press is really a burst of presses over a few
milliseconds. The [`debouncer`](../../common/rtl/debouncer.v) believes a change only when it has
lasted 10 ms.

**3. A press lasts millions of clock cycles.** You want to count it once. The debouncer's
`pressed` output is 1 for exactly one cycle, when the level changes from 0 to 1. This is **edge
detection**.

```mermaid
flowchart LR
    pin[button pin] --> sync[synchronizer] --> filter[stable for 10 ms?] --> edge_[edge detector] --> pulse[one-cycle pulse]
```

## See it

![Bouncing button waveform](images/bounce.svg)

[`press_counter.v`](rtl/press_counter.v) counts the same button twice: properly on
`led[7:0]`, and without debouncing on `led[15:8]`. One press, and the raw count is already at 4.

On the board, `btnU` counts up, `btnD` counts the proper number down, and `btnC` sets both to 0.

## Simulate

Open [`vivado/04-buttons-and-debouncing.xpr`](vivado). A simulated button is perfect, so
[`debouncer_tb`](tb/debouncer_tb.v) has to *make* it bounce, with random delays. It checks that
short glitches never get through, that a press gives exactly one pulse, and that a release gives none.

**Find the bug:** make `sim_bug` active.

<details><summary>Answer</summary>

The counter is not cleared when the input goes back. Short glitches then add up until they count as a
long "press". A test with a single glitch would have passed.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `press_counter` | 36 | 69 | 0 | 0 | +4.84 ns | 194 MHz | passed |
<!-- results:end -->

Look at the end of [`basys3.xdc`](constraints/basys3.xdc). The buttons and LEDs have
`set_false_path`: people are slow, and the synchroniser handles the input, so there is no
timing to meet at these pins. An exception like this always needs a reason, written beside it.

## Try it yourself

1. Add an output that pulses when the button is *released*.
2. Make the count go up repeatedly while the button is held, like a keyboard.
3. Set `STABLE` to 2 in `debouncer_tb.v`. Which check fails first?

**Next:** [05 · Stopwatch](../05-stopwatch-display)
