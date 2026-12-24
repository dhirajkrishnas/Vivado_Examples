# 07 · PWM: a wave of light

A pin can only be 0 or 1, yet these LEDs fade smoothly. **Pulse-width modulation** switches so
fast that only the average counts. The same trick drives motors, heaters and loudspeakers.

**Before this:** [Level 1](../../1-foundations)

## The idea

![PWM at a quarter](images/pwm.svg)

A counter runs from 0 to 255 over and over. The output is 1 while the counter is below `duty`. Here `duty` is
64, so the output is on for 64 of 256 cycles: a quarter of the time, a quarter of the light.

Two more ideas make the wave look good:

- **A triangle from a counter.** Count from 0 to 511. If the top bit is 1, flip the other
  bits. The result climbs from 0 to 255 and falls back. No subtraction is needed.
- **Your eye is not linear.** From 1% to 2% looks like a big step; from 80% to 81% is invisible.
  Squaring the level before using it makes the fade look even. `sw[0]` turns this off so that you can compare.

## The design

[`pwm.v`](rtl/pwm.v) is ten lines. [`light_wave.v`](rtl/light_wave.v) makes 16 copies with
`generate`, each running 1/16 of a wave behind its neighbour. The multiplication and the
selection each have their own register, which gives the signals more time. That is called
**pipelining**, and lesson 14 is all about it.

## Simulate

Open [`vivado/07-pwm-dimming.xpr`](vivado). A full wave lasts two seconds, or 200 million clock cycles. The test
speeds up the *slow* part (`STEP_CYCLES`) and leaves the PWM alone. It then measures the
brightness of all 16 LEDs by counting, and compares it with the value it expects.

**Find the bug:** make `sim_bug` active. The error is small and it is always the same size.

<details><summary>Answer</summary>

`<=` instead of `<`. The output is on for one cycle too many, so `duty = 0` never switches off
completely. On a board, the LEDs would glow faintly in the dark.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `light_wave` | 1268 | 351 | 0 | 0 | +1.16 ns | 113 MHz | passed |
<!-- results:end -->

Sixteen multipliers, and yet look at the DSP column. An 8 x 8 multiplication is small enough
that Vivado prefers ordinary LUTs.

## Try it yourself

1. Put `(* use_dsp = "yes" *)` in front of `reg [15:0] squared;` and build again. What moves where?
2. Make the wave run the other way when `sw[1]` is on.
3. Share one `count` between all 16 PWMs. How many flip-flops do you save?

**Next:** [08 · Memories](../08-memories)
