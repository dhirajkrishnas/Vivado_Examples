# 26 · DDR3 memory

The block RAM of a small FPGA holds a few hundred kilobytes. One picture from a phone does not fit. Next to the FPGA on many boards sits a **DDR3** chip with hundreds of
megabytes. In this lesson you test all 256 MB of it, and measure how fast it really is.

**Before this:** [15 · Clock-domain crossing](../../3-vivado-in-depth/15-clock-domain-crossing), [22 · AXI4-Stream](../../4-systems/22-axi4-stream)

> [!NOTE]
> The Basys 3 has no DDR memory. From here on, the lessons target other boards that the same free Vivado supports. This one is for the **Arty A7-100T**. The simulation needs no board, as always.

## The idea

Inside a DDR3 chip, each bit is a tiny capacitor. That makes it cheap and dense, and awkward:

| Problem | Consequence |
|---|---|
| A capacitor leaks | Every row must be **refreshed** about every 64 ms, or it forgets |
| The capacitors sit in rows of 2 KB | A row must be **opened** before you can read from it, and closed before the next one |
| Opening takes time | Data comes in **bursts** of 8 words, and the next word of an open row is nearly free |
| Data moves on both edges of a fast clock | Every wire needs its own delay, measured again at every start: **calibration** |

Nobody wants to handle all this in every design. A **memory controller** does it. In Vivado it is an IP block, the *Memory Interface Generator* (MIG).
You talk to its *user interface*, which has three separate handshakes: commands, data to write, and data that was read.

```mermaid
flowchart LR
    tester[ddr_tester<br>81 MHz, 128 bits] -->|commands| mig
    tester -->|data to write| mig
    mig[MIG controller<br>IP block] -->|data that was read| tester
    mig <-->|"325 MHz, both edges,<br>16 bits"| chip[(DDR3 chip<br>256 MB)]
```

## How do you test a memory?

"Write 0 everywhere, read 0 everywhere" finds almost nothing: it would also pass if all addresses led to the same place. So `ddr_tester` makes every value from its **address**. It writes
*everything* before it reads the first word back.

Then it reads a second time, jumping to another row for each burst. The data is the same, but the time is not.

## The design

| File | What it does |
|---|---|
| [`ddr_tester.sv`](rtl/ddr_tester.sv) | Writes, reads, jumps, compares, and counts clock cycles |
| [`report_sender.sv`](rtl/report_sender.sv) | Sends the results to a terminal |
| [`ddr_board.sv`](rtl/ddr_board.sv) | Connects them to the controller |
| [`ip/ddr3.prj`](ip/ddr3.prj) | The settings of the controller: which chip, which pins, which speed |
| [`memory_controller.tcl`](tcl/memory_controller.tcl) | Creates the controller from those settings |

## Simulate

Open [`vivado/26-ddr3-memory.xpr`](vivado). The first simulation uses a small [model](tb/memory_model.sv) of the controller. It is quick, and ruder than the real one. It also
answers an important question: *who tests the tester?* The testbench breaks the memory in three ways, and `ddr_tester` must find each fault.

**Find the bug:** make `sim_bug` active.

<details><summary>Answer</summary>

The buggy tester moves on to the next command without looking at `app_rdy`. Whenever the controller was busy, that command is lost. With a controller that is always ready, this
would pass, so a friendly test would never have found it.
</details>

### The real thing

[`tcl/full_simulation.tcl`](tcl/full_simulation.tcl) simulates the real controller together with Micron's model of the memory chip, which complains about every rule that is broken. In the Tcl Console:

```tcl
cd <the tcl folder of this lesson>
source full_simulation.tcl
```

It needs 10 to 15 minutes and simulates about a third of a millisecond. The first third of that is calibration. Then it tests 32 KB:

<!-- speed:start -->
| | Measured |
|---|---:|
| Write, in order | 1086 MB/s |
| Read, in order | 1198 MB/s |
| Read, jumping to another row of the same bank | 178 MB/s |
<!-- speed:end -->

The last number is the most useful one in the whole lesson. It is also the worst case. The chip has eight **banks**, and each bank can keep one row open. In this short test, all jumps stay inside one bank, so the controller must
close a row and open another one every time. In the full test on a board, every jump goes to another bank as well. The controller can then open the next row while the last one is still busy, so the number there should be better.

The box says "1,300 MB/s", but that only holds if you read in order. **Arrange your data so that the things you need together lie next to each other.**

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `ddr_board` | 4509 | 4002 | 0 | 0 | +1.32 ns | – | passed |
<!-- results:end -->

Look at the utilisation report. The controller is by far the largest part of the design.

**On a board** (nobody has tried this yet): `led[0]` means that the memory is calibrated, `led[2]` that all 256 MB are correct, and `led[3]` that something is wrong. A terminal with 115200 baud shows the clock cycles as hexadecimal
numbers. One cycle takes 12.3 ns.

## Do it yourself: create the controller

1. **IP Catalog** → *Memory Interface Generator (MIG 7 Series)*. Page by page you choose the memory chip, the clock and the pins.
   To look around first, double-click `ddr3` in the project of this lesson. All pages are filled in. Leave with *Cancel*.
2. *Verify Pin Changes and Update Design* saves typing all the pins. It wants two files: the settings, `ip/ddr3.prj`, and the pins as constraints, `ip/ddr3/ddr3/user_design/constraints/ddr3.xdc`. Vivado writes the second one when it creates
   the controller for this lesson, so open the project of the lesson first.
3. The pins are not free to choose: DDR3 only works on certain groups of pins. Decide this *before* the circuit board is made.

## Try it yourself

1. Refresh costs time. Calculate how much from the numbers in `ddr3.prj` (`trefi` and `trfc`).
2. Double-click `ddr3` in the project, go to the page with the memory options and change the address mapping from *bank, row, column* to *row, bank, column*. Generate, and run the full simulation again. Which speed should change, and why?
   (`ddr3.prj` is only the recipe. A change in that file does not reach the controller that is already there.) `git restore .` in the lesson folder brings the old one back.
3. Store a picture in the memory and show it on a screen. You need two crossings between clocks (lesson 15), because the screen has its own.

**Next:** [27 · Ethernet](../27-ethernet)
