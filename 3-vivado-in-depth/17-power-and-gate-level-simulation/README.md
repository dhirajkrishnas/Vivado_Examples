# 17 · Power and gate-level simulation

So far you simulated your source code and trusted Vivado to build the same thing. Now you will simulate **what it built**: every LUT, every register, with real
delays. As a bonus, that simulation tells you how often each wire changes, and so how much energy the design uses.

**Before this:** [16 · Strategies and floorplanning](../16-strategies-and-floorplanning)

## The idea

A chip uses energy mostly when wires *change*. A multiplier whose inputs change works hard, even if nobody needs the result. So the cheapest way to
save power is to keep things still.

[`loudness_always.sv`](rtl/loudness_always.sv) takes samples from 16 microphones, squares them and adds them up. A useful set arrives in only one
of ten cycles. [`loudness_gated.sv`](rtl/loudness_gated.sv) does the same, but each register loads only if there is something new for it:

```verilog
if (valid[0]) square[i] <= a[i] * a[i];
```

That is a clock enable again, the old friend from [lesson 03](../../1-foundations/03-registers-and-clock-enables). It takes no extra logic, because every register in the chip has one.

![Gated](images/gated.svg)

## Simulate the source code

Open [`vivado/17-power-and-gate-level-simulation.xpr`](vivado) and run the simulation as usual.

**Find the bug:** make `sim_bug` active. The answers are right, but each belongs to the set before it.

<details><summary>Answer</summary>

One enable uses `valid[0]` instead of `valid[1]`, so that register loads one cycle too early and catches the previous product. When you gate a pipeline, every stage needs the
`valid` of *its own* moment.
</details>

## Simulate the chip

1. In Design Runs, right-click `impl_loudness_gated` → **Make Active**, and launch it.
2. **Run Simulation** → **Run Post-Implementation Timing Simulation**.

The same testbench now drives the routed netlist. Zoom in on a clock edge: the outputs do not change at once. They arrive one after another, some of them flickering
first. In the source code there was no such thing.

Four rules make a testbench work for both:

- Use only the ports of the design. Names inside it have changed.
- Give those ports simple shapes. A port that is an array of arrays comes back as many separate ports.
- Change inputs a little *after* the clock edge, as a real source would.
- Wait 100 ns before you start. The chip resets itself during that time.

**When is this worth it?** It is slow, so not every day. It finds what the source code hides: a wrong timing exception, a register without a starting value, or source code that
simulates differently from what it builds.

## Measure the power

**Report Power** always gives an answer. Without help, it assumes that wires change at an average rate. To give it the real numbers:

1. In **Settings** → **Simulation** → the *Simulation* tab, set `xsim.simulate.saif` to a file name, and turn on `xsim.simulate.saif_all_signals`.
2. Run the simulation above again. It writes the activity of every wire into that file.
3. Open the implemented design of the same run: **Report Power** → *Switching* tab → choose the file.

That was `loudness_gated`. Now the same for `loudness_always`. Its run is `impl_1`, but the [testbench](tb/loudness_tb.sv) tests `loudness_gated` unless you define
the macro `DUT`:

1. Right-click `impl_1` → **Make Active**, and launch it.
2. Type this in the Tcl Console. (The same setting is in **Settings** → **Simulation** → *Compilation* tab → *Verilog options*.)

   ```tcl
   set_property verilog_define {DUT=loudness_always} [get_filesets sim_1]
   ```

3. Give `xsim.simulate.saif` a second file name, and repeat steps 2 and 3 of the first list with this run.

To go back, make `impl_loudness_gated` active and set `verilog_define` to `{}`.

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks | Dynamic power |
|---|---:|---:|---:|---:|---:|---:|---|---:|
| `loudness_always` | 334 | 177 | 0 | 16 | +0.79 ns | 192 MHz | passed | 54 mW |
| `loudness_gated` | 334 | 177 | 0 | 16 | +0.30 ns | 175 MHz | passed | 9 mW |
<!-- results:end -->

Both have the same size and give the same answers, but the gated one uses about a sixth of the dynamic power. Vivado's guess *without* the activity file is nearly the same for both:
it cannot know that a new set arrives only once in ten cycles.

Look at the *Confidence level* in the report. It says how much of the number was measured and how much was guessed.

## Try it yourself

1. Change the test so that a set arrives in every cycle, and measure both designs again. How large is the difference between the two now?
2. *Static* power flows even when nothing moves. Find it in the report. Which setting does it depend on most?
3. Look at the power of `chacha_block` from lesson 16. Which part uses the most?

**Next:** [18 · On-chip debug](../18-on-chip-debug)
