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

Every press sends one line of 1024 digits, 20 µs each. The line takes about a tenth of a second to send; press again after that. In the simulation (where all times are shorter) this line arrives, written here with the repeats counted:

```text
64x0   12x1 6x0   11x1 6x0   12x1 6x0   11x1 6x0   250x1   1x3   1xF   638xB
before |---------- four bounces ---------------|   waiting  |     |     LED on
the press                                          to be sure  debounced  LED switches
```

## Simulate

Open [`vivado/18-on-chip-debug.xpr`](vivado). `logic_analyser_tb` probes a counter, so every sample tells when it was taken. `capture_board_tb` presses a
bouncing button, holds it down, and reads the answer from the serial line, as your computer would.

**Find the bug:** make `sim_bug` active. The trigger position is off by one, but not in every run. Why not?

<details><summary>Answer</summary>

The trigger is noticed in *any* clock cycle, while samples are taken only in some. If the trigger comes between two samples, the machine starts
to count one sample too soon. Whenever a design has a clock enable, ask for every condition: does it need the enable too?
</details>

## Vivado's ILA

The **Integrated Logic Analyzer** does the same with more comfort: trigger conditions, and waveforms on your screen over the USB
programming cable. There are two ways to add one:

- **From the netlist**, without touching the code. Mark signals with `(* mark_debug = "true" *)`, run synthesis, open the synthesised design, and choose
  **Tools** → **Set Up Debug**. The wizard writes lines like those in [`debug_ila.xdc`](constraints/debug_ila.xdc). This is what `impl_capture_board_ila` uses.
- **From the IP Catalog**: search for *ILA* and connect it in your code like any other module.

**How long can it watch?** An ILA normally stores a sample in *every* clock cycle. With 1024 samples of 10 ns that is about 10 µs. A bouncing
button takes milliseconds, so you would see one edge and nothing else. Our own analyser stores a sample only every 20 µs, and so it sees 20 ms:

```text
time you can see = number of samples x time between two samples
```

The ILA can do that too. It is called **capture control**, and you must ask for it when you add the core: `C_EN_STRG_QUAL` in the constraints, or a tick at *Capture Control* in the
IP Catalog. Then you give it a condition for storing a sample. Ours is `sample_en`, which is why the ILA watches that signal as well.

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `capture_board` | 120 | 101 | 0.5 | 0 | +4.87 ns | 195 MHz | passed |
| `capture_board_ila` | 1305 | 2076 | 1 | 0 | +3.45 ns | 153 MHz | passed |
<!-- results:end -->

Compare the two rows. The instrument is far larger than the circuit it watches. It uses the space, the memory and the timing margin of your
design, so take it out when you are done.

With a board:

1. **Open Hardware Manager** → **Program Device**. The `.ltx` file next to the bitstream holds the names of the probes. The ILA dashboard opens.
2. *Settings*: set **Capture mode** to *BASIC* and **Trigger position in window** to 64. In the middle, where it starts, there is too little time left to see the LED switch.
3. *Capture Setup*: press **+**, add `sample_en`, and set its value to `1`.
4. *Trigger Setup*: press **+**, add `probe`, and set its value to `XXX1` in binary. `X` means "any"; the last digit is bit 0, the button.
5. Press **Run Trigger**, then press the button on the board.

> The free edition of Vivado 2026.1 and later is called BASIC. According to [AMD](https://docs.amd.com/r/2026.1-English/ug973-vivado-release-notes-install-license/Feature-Availability-by-Subscription-Tier),
> it can no longer add an ILA to the netlist, so `impl_capture_board_ila` needs 2025.2 or a paid edition. An ILA from the IP Catalog
> still works there, with up to 5 probes. This one has 2.

## The VIO: switches and LEDs on your screen

The **VIO** (Virtual Input/Output) is the sister of the ILA. It does not record. It shows signals on the screen and lets you set others from there. It is handy if your board has too few
switches, or stands in another room.

1. In the **IP Catalog**, search for *VIO*. Ask for one input probe, 4 bits wide, and one output probe, 1 bit wide. Generate it as `vio_0`.
2. Connect it in `capture_board.sv`:

   ```systemverilog
   logic virtual_button;
   vio_0 u_vio (.clk(clk), .probe_in0(probe), .probe_out0(virtual_button));
   ```

3. Replace `btnL` by `btnL | virtual_button` in the two places where it is used, and build.
4. Program the board. In the VIO dashboard, press **+** and add both probes. Right-click the output → **Toggle Button**. Each click now changes the signal in the chip.

The screen is updated about twice a second at best. So use the VIO for things that change slowly, such as a mode, a reset or an error flag, and the ILA for everything else.
Try it: the recording of a virtual button shows no bounces at all.

## Make it stay

A bitstream is gone when the power goes off. The Basys 3 can load it from a flash memory instead:

1. Open the implemented design. In **Settings** → **Bitstream** → **Configure additional bitstream settings**, choose compression, a configuration rate of 33 MHz and an SPI bus width of 4.
   Save the constraints, and run **Generate Bitstream** again. The old bitstream does not have these settings.
2. Create a memory file: **Tools** → **Generate Memory Configuration File**. Choose format *MCS*, size 4 MB and interface *SPIx4*, and load the `.bit` file at address 0. The interface must match
   the bus width in step 1.
3. In the Hardware Manager, right-click the chip → **Add Configuration Memory Device**. Basys 3 boards come with one of two memories: Spansion `s25fl032p` or Macronix `mx25l3233f`. Read the
   print on the memory chip if you are not sure. Then program it with the `.mcs` file.
4. Set the mode jumper on the board to *QSPI*, and switch the power off and on.

## Try it yourself

1. Trigger when the button is *released* instead. The analyser waits until the trigger has been 0 for a while. Why does that make this easy?
2. Record only *changes*, together with the time of each. How much longer can you watch with the same memory?
3. Make the trigger wait for `btnR` to be down as well. That is what an ILA calls a *trigger condition*.

**Next:** [19 · Tcl and version control](../19-tcl-and-version-control)
