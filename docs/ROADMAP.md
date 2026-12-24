# Roadmap

Goal: one repository that takes a beginner from a first LED to systems that professionals
build, using only Vivado 2025.2 Standard, which is free. Every claim is backed by a test or
a report that you can produce again yourself.

## How a lesson works

Open the `.xpr` file in the lesson's `vivado/` folder. Everything happens in the Vivado GUI:

| In the project | What it is |
|---|---|
| `sim_1` | Testbenches that check themselves and print PASS or FAIL |
| `sim_bug` | The same tests with a planted bug swapped in, for you to find |
| `impl_1` | The design for the board, with automatic checks after routing |
| Extra design runs | Other versions of the design, to compare size and speed |

## Curriculum

"Tested" means the testbenches pass, the planted bug is caught and, where there is a board
design, it has been built and has passed the checks. No lesson has been tried on a real
board yet.

### Level 1: Foundations

| # | Lesson | Vivado skill | Status |
|---|---|---|---|
| 00 | Switches to LEDs | The whole flow once | Tested |
| 01 | Adders | Schematics, first testbench, comparing design runs | Tested |
| 02 | Calculator ALU | Exhaustive testing, latches | Tested |
| 03 | Registers and clock enables | First timing report; why not to divide a clock | Tested |
| 04 | Buttons | Metastability, debouncing | Tested |
| 05 | Stopwatch | Multiplexed display, reusable modules | Tested |
| 06 | Combination lock | State machines and how Vivado encodes them | Tested |

### Level 2: Building blocks

| # | Lesson | Vivado skill | Status |
|---|---|---|---|
| 07 | PWM | Simulating slow designs quickly | Tested |
| 08 | Memories | Registers, LUT RAM, block RAM, ROM files | Tested |
| 09 | UART | Protocols, tolerance to clock error | Tested |
| 10 | FIFO | Assertions and functional coverage | Tested |
| 11 | VGA | Pixel timing, saving pictures from simulation | Tested |

### Level 3: Vivado in depth

| # | Lesson | Vivado skill | Status |
|---|---|---|---|
| 12 | Constraints and I/O timing | Clocks, input and output delays, exceptions | Tested |
| 13 | Clocking | MMCM, clock buffers, Clocking Wizard | Tested |
| 14 | Timing closure | Taking a failing path to passing | Tested |
| 15 | Clock-domain crossing | Asynchronous FIFO, `report_cdc` | Tested |
| 16 | Strategies and floorplanning | Synthesis attributes, run strategies, Pblocks | Tested |
| 17 | Power and gate-level simulation | Activity files, post-route simulation | Tested |
| 18 | On-chip debug | ILA and VIO, bitstream settings, flash | Tested |
| 19 | Tcl and version control | Project and non-project flows | Tested |

### Level 4: Systems

| # | Lesson | Vivado skill | Status |
|---|---|---|---|
| 20 | FIR filter | DSP slices, pipelining | Tested |
| 21 | AXI4-Lite peripheral | Register maps, packaging IP | Tested |
| 22 | AXI4-Stream | Streaming, AXI Verification IP | Tested |
| 23 | MicroBlaze V | Block designs, software on a soft processor | Tested |
| 24 | HLS | From C++ to hardware | Tested |
| 25 | Dynamic Function eXchange | Replacing part of a running design | Tested |

### Level 5: Memory and links

These need hardware that the Basys 3 does not have, so they target other boards with chips
that the same free Vivado supports. They are simulated and built, not run on a board.

| # | Lesson | Target | Status |
|---|---|---|---|
| 26 | DDR3 memory | Arty A7-100T, `xc7a100tcsg324-1` | Tested |
| 27 | Ethernet | Arty A7-100T | Tested |
| 28 | High-speed transceivers | LiteFury, `xc7a100tfgg484-2L` | Tested |
| 29 | PCI Express | LiteFury | Tested |
| 30 | Zynq: ARM processor and FPGA together | PYNQ-Z2, `xc7z020clg400-1` | Tested |

Versal and UltraScale+ are described in the docs only. They need far more memory than the
computer this repository is tested on.

### Projects

| Project | What it proves |
|---|---|
| **A. RISC-V processor** | An RV32I core: single-cycle, then a five-stage pipeline, checked against the official instruction tests |
| **B. A game on your own computer** | That processor with the UART and VGA from Level 2, running a game written in C |
| **C. UVM testbench** | Professional verification of the FIFO |

## Editions

Built and tested with Vivado 2025.2 Standard, which needs no licence. From 2026.1 the free
tier is called BASIC and needs a free yearly licence. According to AMD's UG973 it leaves out
some features used here: coverage reports (part of lesson 10), some debug flows (part of
lesson 18) and Dynamic Function eXchange (lesson 25). Those lessons say so.

## Rules for every design

- One clock per domain. Slow behaviour uses clock enables, never a divided clock.
- Every input from outside goes through a synchroniser.
- Every timing exception has a comment that justifies it.
- A testbench works out the right answer a different way from the design.
- A planted bug must make the tests fail; a compile error does not count.
- Verilog in Levels 1 and 2; SystemVerilog from lesson 10, where it earns its place.
- No college material: no lab text, specifications, figures or templates.
