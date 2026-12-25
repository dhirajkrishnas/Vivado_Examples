# Learn FPGA design with Vivado

[![Tests](https://github.com/dhirajkrishnas/Vivado_Examples/actions/workflows/tests.yml/badge.svg)](https://github.com/dhirajkrishnas/Vivado_Examples/actions/workflows/tests.yml)

A free, hands-on course that starts with one LED and works up to complete systems. It uses the free
**Vivado 2025.2 Standard** (only lesson 24 also needs the free Vitis). **You do not need a board**: every lesson works in simulation, down to
pictures read back from a simulated monitor cable.

<p align="center"><img src="6-projects/b-snake/images/snake.png" width="440" alt="The game Snake"><br>
<em>What you can build by the end: a game in C, on a processor, a screen and a memory of your own.<br>This picture was read from the simulated monitor cable.</em></p>

## Start here

1. [Install Vivado and get this repository](docs/setup.md)
2. Open `1-foundations/00-switches-to-leds/vivado/00-switches-to-leds.xpr` in Vivado (on Windows, double-click it)
3. Follow [lesson 00](1-foundations/00-switches-to-leds)

## Which way through?

| You | Your route |
|---|---|
| **are new to all this** | Every lesson in order, from 00. Keep [Verilog on one page](docs/verilog.md) and the [glossary](docs/glossary.md) open beside it |
| **know Verilog and want to learn Vivado** | 00 and 03 to see how the projects work, then all of Level 3. After that 23 (block designs) and 25 (changing part of a running chip) |
| **prepare for an interview** | 02 (latches), 03 and 04 (clocks, metastability), 06 (state machines), 10 (FIFO), 14 (timing), 15 (clock-domain crossing), 22 (valid and ready), then project C (UVM). Find each planted bug before you open the answer |
| **want to build processors** | Levels 1 and 2, then 14, project A and project B. For AMD's processors: 21, 22, 23 and 30 |

When you want to build something of your own, read [Your own project](docs/your-own-project.md).

## What makes it different

- **Every design is tested.** The testbenches check themselves and say PASS or FAIL.
- **Every lesson has a planted bug** (except 24). The tests catch it. Can you find it?
- **Every number is measured.** Size and speed come from real builds, collected in one [results table](docs/RESULTS.md).
- **Mistakes are part of it.** You also build designs that go wrong, and learn how Vivado tells you.

## The lessons

### Level 1 · Foundations

| | Lesson | You will learn |
|---|---|---|
| 00 | [Switches to LEDs](1-foundations/00-switches-to-leds) | Vivado from start to finish |
| 01 | [Adders](1-foundations/01-adders) | Modules, and why `+` beats gates |
| 02 | [Calculator ALU](1-foundations/02-calculator-alu) | Choosing between operations; accidental latches |
| 03 | [Registers and clock enables](1-foundations/03-registers-and-clock-enables) | Clocks, and your first timing report |
| 04 | [Buttons and debouncing](1-foundations/04-buttons-and-debouncing) | Bringing the outside world in safely |
| 05 | [Stopwatch](1-foundations/05-stopwatch-display) | Four digits on seven wires |
| 06 | [Combination lock](1-foundations/06-combination-lock) | State machines |

### Level 2 · Building blocks

| | Lesson | You will learn |
|---|---|---|
| 07 | [PWM](2-building-blocks/07-pwm-dimming) | Smooth fading from on and off |
| 08 | [Memories](2-building-blocks/08-memories) | Registers, LUT RAM, block RAM and ROM |
| 09 | [UART](2-building-blocks/09-uart) | Talking to a computer |
| 10 | [FIFO](2-building-blocks/10-fifo-and-coverage) | Assertions and functional coverage |
| 11 | [VGA](2-building-blocks/11-vga) | Drawing on a monitor |

### Level 3 · Vivado in depth

| | Lesson | You will learn |
|---|---|---|
| 12 | [Constraints and I/O timing](3-vivado-in-depth/12-constraints-and-io-timing) | Telling Vivado about the chips outside |
| 13 | [Clocking](3-vivado-in-depth/13-clocking) | Making new clocks, and starting up safely |
| 14 | [Timing closure](3-vivado-in-depth/14-timing-closure) | From failing to 200 MHz |
| 15 | [Clock-domain crossing](3-vivado-in-depth/15-clock-domain-crossing) | Two clocks that never agree |
| 16 | [Strategies and floorplanning](3-vivado-in-depth/16-strategies-and-floorplanning) | One cipher, five builds |
| 17 | [Power and gate-level simulation](3-vivado-in-depth/17-power-and-gate-level-simulation) | Simulating the finished chip |
| 18 | [On-chip debug](3-vivado-in-depth/18-on-chip-debug) | Build a logic analyser, then use Vivado's |
| 19 | [Tcl and version control](3-vivado-in-depth/19-tcl-and-version-control) | Vivado without clicking |

### Level 4 · Systems

| | Lesson | You will learn |
|---|---|---|
| 20 | [FIR filter](4-systems/20-fir-filter) | Sound through DSP blocks, in three shapes |
| 21 | [AXI4-Lite peripheral](4-systems/21-axi4-lite-peripheral) | How a processor switches on an LED |
| 22 | [AXI4-Stream](4-systems/22-axi4-stream) | Finding edges in a picture as it flows through |
| 23 | [MicroBlaze V](4-systems/23-microblaze-v) | Draw a computer, then program it in C |
| 24 | [High-level synthesis](4-systems/24-high-level-synthesis) | The same edge filter, written in C++ (needs Vitis) |
| 25 | [Dynamic Function eXchange](4-systems/25-dynamic-function-exchange) | New hardware while the old keeps running |

### Level 5 · Memory and links

These need more than a Basys 3 offers. They are simulated and built for boards that have it.

| | Lesson | You will learn |
|---|---|---|
| 26 | [DDR3 memory](5-memory-and-links/26-ddr3-memory) | Testing 256 MB, and why the order of reading matters |
| 27 | [Ethernet](5-memory-and-links/27-ethernet) | Hardware that answers a ping |
| 28 | [High-speed transceivers](5-memory-and-links/28-high-speed-transceivers) | Gigabits over two wires |
| 29 | [PCI Express](5-memory-and-links/29-pci-express) | A card inside the computer |
| 30 | [Zynq](5-memory-and-links/30-zynq) | An ARM processor and an FPGA in one chip, working on the same picture |

### Projects

| | Project | What it proves |
|---|---|---|
| A | [A RISC-V processor](6-projects/a-riscv-processor) | Five stages, checked with the official instruction tests, running C |
| B | [Snake](6-projects/b-snake) | Your processor, your graphics, your game |
| C | [UVM testbench](6-projects/c-uvm-fifo) | Testing the way chip companies do |

The [roadmap](docs/ROADMAP.md) shows how everything fits together.

## What has been tested, and what has not

All testbenches pass in Vivado's simulator, and all designs were built with Vivado 2025.2: for the Basys 3 (`xc7a35tcpg236-1`), and in Level 5 for the Arty A7-100T, the LiteFury and the PYNQ-Z2.
**Nothing has been tried on a real board yet.** If you run a lesson on yours, please [open an issue](https://github.com/dhirajkrishnas/Vivado_Examples/issues/new/choose) and say how it went.

## More

[Setup and troubleshooting](docs/setup.md) · [Verilog on one page](docs/verilog.md) · [Glossary](docs/glossary.md) · [Your own project](docs/your-own-project.md) ·
[The build checks](docs/build-checks.md) · [Contributing](CONTRIBUTING.md) · [Maintaining this repository](docs/maintaining.md) · [Using an AI agent with Vivado](docs/vivado-mcp.md)

Free to use and share under the [MIT licence](LICENSE). The RISC-V instruction tests in project A are not ours; they have [their own licence](6-projects/a-riscv-processor/tests/LICENSE.riscv-tests).
