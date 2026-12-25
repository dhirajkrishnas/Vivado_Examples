# 28 · High-speed transceivers

An ordinary pin of an FPGA manages about a gigabit per second. Some pins are different: behind them sits a **transceiver**, which sends 5 gigabits per second and more over a single pair of wires.
PCI Express, SATA, DisplayPort and fast networks all work like this. In this lesson you first build a slow one, to see what happens inside, and then use the real one.

**Before this:** [22 · AXI4-Stream](../../4-systems/22-axi4-stream), [15 · Clock-domain crossing](../../3-vivado-in-depth/15-clock-domain-crossing)

> [!NOTE]
> The Basys 3 has transceivers in its chip, but they are not connected to anything. This lesson is for the **LiteFury**, a small PCI Express card with an Artix-7 100T.

## The idea

A serial cable at that speed has no room for a clock wire. A clock would arrive at a slightly different moment than the data, and on a circuit board, a bit at 5 Gbit/s is only 3 cm long. So the receiver has to find out by itself
**when** a bit begins and **where** a byte begins.

| Problem | Solution |
|---|---|
| When does a bit begin? | The receiver adjusts its own clock to the edges in the signal. So there must always be edges |
| The line passes through capacitors, which block steady voltages | Send as many ones as zeros |
| Where does a byte begin? | Now and then, send a pattern that can never occur in data: a **comma** |

One code solves all three. **8b/10b** turns every 8 bits into 10. It costs a fifth of the speed.

```mermaid
flowchart LR
    data[bytes] --> enc[encoder] --> ser[one bit after the other] --> line((two wires))
    line --> des[collect ten bits] --> align[find the comma] --> dec[decoder] --> out[bytes]
```

## The design

| File | What it does |
|---|---|
| [`code_8b10b_pkg.sv`](rtl/code_8b10b_pkg.sv) | The code itself |
| [`encoder_8b10b.sv`](rtl/encoder_8b10b.sv), [`decoder_8b10b.sv`](rtl/decoder_8b10b.sv) | There and back. The encoder keeps count of the ones and zeros |
| [`slow_link.sv`](rtl/slow_link.sv) | A complete link at one bit per clock cycle |
| [`link_tester.sv`](rtl/link_tester.sv) | Sends numbers, checks what comes back, counts the errors |
| [`transceiver_board.sv`](rtl/transceiver_board.sv) | The same tester on a real transceiver |

## Simulate

Open [`vivado/28-high-speed-transceivers.xpr`](vivado). The testbench is a cable with an unknown length. It also measures what the code promises:

```text
longest row of equal bits: 5.  Ones minus zeros: from -1 to 5
```

Then it flips one bit, and finally cuts the cable.

**Find the bug:** make `sim_bug` active. Every byte still arrives correctly! Why does the test fail all the same?

<details><summary>Answer</summary>

The encoder has forgotten to keep count. So it always picks the version with more ones. The decoder understands both versions and does not mind. But there are now far more ones than zeros on the line. In
a simulation the data still arrives. On a real line, behind a capacitor, the signal would slowly drift away until the receiver sees only ones. *Test what the standard promises, not only what your own receiver accepts.*
</details>

## The real one

You do not need to program a transceiver register by register. Two IP blocks in the catalog do it for you:

| IP block | What you get |
|---|---|
| **7 Series FPGAs Transceivers Wizard** | One transceiver, with all of its settings |
| **Aurora 8B10B** | A complete link: transceiver, alignment, start-up, and an AXI4-Stream on both sides |

[`transceiver_board.sv`](rtl/transceiver_board.sv) uses Aurora at 5 Gbit/s. The signal goes out of the transmitter and, still inside the chip, straight back into the receiver. This is called **loopback**, and it is the first thing
to try on every new board: if it fails, the cable is not to blame.

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `transceiver_board` | 584 | 1008 | 0 | 0 | +4.62 ns | 296 MHz | passed |
| `slow_link` | 66 | 62 | 0 | 0 | +1.47 ns | 283 MHz | passed |
<!-- results:end -->

**On a board** (nobody has tried this yet): the card gets its power and the 100 MHz clock of the transceiver from the M.2 slot of a computer. A computer may switch that clock off when nobody asks for it, so the design asks with the pin `clkreq_n`.
Load the bitstream over JTAG while the computer is running. Save your work first: the computer may stop when a card changes while it is running.

`led[0]` shows that the link is up. `led[1]` blinks while data flows. `led[2]` lights up after the first error and stays on until the reset.

To judge a real cable, use the IP block **IBERT**. It shows an *eye diagram* in the Hardware Manager: how far may the sampling moment move, in time and in voltage, before errors appear? The wider the eye, the safer the link.

## Try it yourself

1. In `slow_link`, count how many commas are sent when `in_valid` is always 1. What happens to a receiver that is switched on late?
2. Send bits through a wire between two Pmod pins of a Basys 3 with `slow_link`. Start with 100 million per second, the clock of the board. Sender and receiver share that clock, so its *speed* is right. But the way out and back in takes
   several nanoseconds, so a bit may change just when the receiver looks. If you see errors, receive with a second clock from an MMCM (lesson 13) and shift its phase until they stop. Then try 200 million.
3. Look up the 64b/66b code. It costs only 3 % in place of 20 %. What does it give up?

**Next:** [29 · PCI Express](../29-pci-express)
