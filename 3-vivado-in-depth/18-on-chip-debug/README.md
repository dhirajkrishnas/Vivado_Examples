# 18 · On-chip debug

The simulation passes, the timing passes, and the board does something else. You cannot put a probe on a wire inside a chip, but you can build the
measuring instrument *into* it. First you will build a small logic analyser yourself. Then you will swap in Vivado's and know exactly what it does.

**Before this:** [17 · Power and gate-level simulation](../17-power-and-gate-level-simulation)

## The idea

A logic analyser is a memory that never stops recording. When the **trigger** comes, it records a bit longer and then stops. So the memory
also shows what happened *before* the trigger, and that is usually where the cause is.

```text
samples   . . . . . . . . . T . . . . . . . . . . . .
                  <- PRE ->  <---- DEPTH - PRE ----->
```

We point it at something no simulation can tell you: how your own push button really bounces.

## The design

| File | What it does |
|---|---|
| [`logic_analyser.sv`](rtl/logic_analyser.sv) | Block RAM used in a circle, and a four-state machine |
| [`capture_printer.sv`](rtl/capture_printer.sv) | Turns 1024 samples into text |
| [`capture_board.sv`](rtl/capture_board.sv) | A button, a debouncer and an LED, all being watched. The recording goes to the USB serial port |

Every press sends one line of 1024 digits, 20 µs each. In the simulation (where all times are shorter) this line arrives, written here with the repeats counted:

```text
64x0   12x1 6x0   11x1 6x0   12x1 6x0   11x1 6x0   250x1   1x3   1xF   638xB
before |---------- four bounces ---------------|   waiting  |     |     LED on
the press                                          to be sure  debounced  LED switches
```

## Simulate

Open [`vivado/18-on-chip-debug.xpr`](vivado). `logic_analyser_tb` probes a counter, so every sample tells when it was taken. `capture_board_tb` presses a
bouncing button and reads the answer from the serial line, as your computer would.

**Find the bug:** make `sim_bug` active. The trigger position is off by one, but not in every run. Why not?

<details><summary>Answer</summary>

The trigger is noticed in *any* clock cycle, while samples are taken only in some. If the trigger comes between two samples, the machine starts
to count one sample too soon. Whenever a design has a clock enable, ask for every condition: does it need the enable too?
</details>

## Vivado's ILA

The **Integrated Logic Analyzer** does the same with more comfort: trigger conditions, and waveforms on your screen over the USB
programming cable. There are two ways to add one:

- **From the netlist**, without touching the code. Mark signals with `(* mark_debug = "true" *)`, run synthesis, open the synthesised design, and choose
  **Set Up Debug**. The wizard writes lines like those in [`debug_ila.xdc`](constraints/debug_ila.xdc). This is what `impl_capture_board_ila` uses.
- **From the IP Catalog**: search for *ILA* and connect it in your code like any other module.

Its sister, the **VIO**, gives you virtual switches and LEDs on the screen. It is handy if your board has too few.

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `capture_board` | 119 | 101 | 0.5 | 0 | +4.58 ns | 185 MHz | passed |
| `capture_board_ila` | 1145 | 1852 | 1 | 0 | +3.74 ns | 160 MHz | passed |
<!-- results:end -->

Compare the two rows. The instrument is far larger than the circuit it watches. It uses the space, the memory and the timing margin of your
design, so take it out when you are done.

With a board: **Open Hardware Manager** → **Program Device** (the `.ltx` file next to the bitstream holds the names of the probes) → set `probe[0] == 1` as the trigger → press the button.

> From Vivado 2026.1 the free edition limits the ILA to 5 probes and 1024 samples, according to AMD. This one uses 1 probe and 1024 samples.

## Make it stay

A bitstream is gone when the power goes off. The Basys 3 can load it from a flash memory instead:

1. In **Settings** → **Bitstream** → **Configure additional bitstream settings**, choose compression and a higher configuration rate.
2. Create a memory file: **Tools** → **Generate Memory Configuration File**.
3. In the Hardware Manager, **Add Configuration Memory Device**, and program it. Set the mode jumper on the board to *QSPI*.

## Try it yourself

1. Trigger when the button is *released* instead.
2. Record only *changes*, together with the time of each. How much longer can you watch with the same memory?
3. Make the trigger wait for `btnR` to be down as well. That is what an ILA calls a *trigger condition*.

**Next:** [19 · Tcl and version control](../19-tcl-and-version-control)
