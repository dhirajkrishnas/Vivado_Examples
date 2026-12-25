# 20 · FIR filter

Remove the high tones from a sound, and leave the low ones as they are. This is where FPGAs shine: 32 multiplications for every sample, all at the same time.
You will build one filter in three shapes, and see that the shape decides nearly everything.

**Before this:** [19 · Tcl and version control](../../3-vivado-in-depth/19-tcl-and-version-control)

## The idea

A FIR filter is a weighted average of the newest samples. The weights, called **coefficients**, decide which tones survive:

```text
result = c0 × newest + c1 × the one before + ... + c31 × 31 samples ago
```

[`make_coefficients.py`](make_coefficients.py) works them out: keep everything below 6 kHz, at 48,000 samples a second. Hardware prefers whole numbers, so 32768 stands
for 1.0. This is called **fixed point**. At the end, the sum is divided by 32768 again: rounded, and stopped at the largest value instead of wrapping round.

Samples and coefficients are **signed** numbers ([lesson 02](../../1-foundations/02-calculator-alu)). A signed 16 × 16 bit product has 32 bits, and adding 32 of them can need 5 bits more. The filters use 40, so
nothing overflows on the way. Every number in such an expression must be `signed`: with a single unsigned one in it, Verilog calculates the whole expression without signs, and a small negative sample becomes a huge positive one.

The chip has 90 **DSP48** blocks. Each contains a multiplier, an adder and registers, and has a fast private wire to its neighbour.

## Three shapes

| File | Shape | Multipliers | Samples per second at 100 MHz |
|---|---|---:|---:|
| [`fir_direct.sv`](rtl/fir_direct.sv) | The formula as it stands: 32 products, one huge addition | 32 | 100 million, but see [Build](#build): it cannot run that fast |
| [`fir_systolic.sv`](rtl/fir_systolic.sv) | A chain of equal cells that pass the sum along | 32 | 100 million |
| [`fir_serial.sv`](rtl/fir_serial.sv) | One multiplier that does all the work in turn | 1 | about 2.7 million |

The systolic one is clever: samples move at half the speed of the sums, so each product meets the right sum. No cell needs a wire that is longer than the way to its neighbour.

## Simulate

Open [`vivado/20-fir-filter.xpr`](vivado). All three must give exactly the numbers of the formula: for tones, for noise, and for the loudest sound possible. In the waveform
window you can *see* the filter work. `sample` and `result` hold one entry for each of the three designs. Open both with the arrow, select `[1]` in each (the systolic filter), and right-click: **Radix** → **Signed Decimal**, then
**Waveform Style** → **Analog**. The 12 kHz tone goes in and hardly anything comes out.

**Find the bug:** make `sim_bug` active. The result is not silly, only wrong.

<details><summary>Answer</summary>

The samples skip one of the two registers in each cell. Now they move at the same speed as the sums, and every product lands in the same sum: the filter has become one big multiplication.
</details>

## Build

All three are asked to run at 303 MHz:

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `fir_direct` | 19 | 525 | 0 | 32 | -52.67 ns | 18 MHz | **failed** |
| `fir_systolic` | 21 | 52 | 0 | 32 | +0.28 ns | 331 MHz | passed |
| `fir_serial` | 60 | 68 | 0 | 1 | +0.01 ns | 304 MHz | passed |
<!-- results:end -->

`fir_direct` misses by far: its 32 products run through one long chain of additions, all in a single clock cycle. The systolic filter does the same multiplications at full speed, because
every cell has only one addition to do before the next register. The serial filter keeps up with the same clock and uses a single multiplier. Its price is time: 37 cycles for each sample.

The right shape depends on the job. For sound, the serial one is more than fast enough and leaves 89 multipliers for other things. For a radio, only the systolic one will do.

> Vivado also has a **FIR Compiler** in the *IP Catalog*. It picks the shape for you. After this lesson you know what it is choosing between.

## Try it yourself

1. The coefficients are symmetric: the first equals the last. A DSP48 can add two samples *before* it multiplies. Use that to halve the number of multipliers.
2. Make a high-pass filter: change the sign of every second coefficient in the Python script. Now only tones above 18 kHz come through. The testbench complains, because it still expects to hear 1 kHz. Send it a tone of 22 kHz in its place.
3. Look up the *DSP48E1* in the **Language Templates** and find `AREG`, `MREG` and `PREG` in your implemented design. Which of your registers went where?

**Next:** [21 · AXI4-Lite peripheral](../21-axi4-lite-peripheral)
