# 23 · MicroBlaze V: a processor of your own

Some jobs are easier in software: text, menus, decisions. **MicroBlaze V** is a complete RISC-V processor that Vivado builds from ordinary LUTs. In this lesson you draw a system around it,
connect the peripheral you wrote in lesson 21, and run a C program on it.

**Before this:** [21 · AXI4-Lite peripheral](../21-axi4-lite-peripheral)

## The idea

Nobody types a system like this by hand. You draw it, in a **block design**:

```mermaid
flowchart LR
    subgraph system [block design: system]
        cpu[MicroBlaze V] <--> mem[32 KB memory<br>program and data]
        cpu <--> bus[AXI Interconnect]
        bus <--> uart[AXI UART Lite]
        bus <--> panel["axi_panel (lesson 21)"]
        mdm[debugger] --- cpu
    end
    pc[terminal] <--> uart
    panel <--> leds[LEDs, switches, button]
```

Every block has a place in the **address map**. The software reaches a block by reading and writing there:

| Block | Address |
|---|---|
| Memory | `0x0000_0000` |
| UART | `0x4060_0000` |
| Panel | `0x44A0_0000` |

## The files

| File | What it is |
|---|---|
| [`bd/system/system.bd`](bd/system) | The block design |
| [`tcl/block_design.tcl`](tcl/block_design.tcl) | The same drawing as commands. Read it next to the picture |
| [`soc_board.v`](rtl/soc_board.v) | Connects the drawing to the pins |
| [`software/main.c`](software/main.c) | The program |
| [`software/start.S`](software/start.S) | What must happen before `main`: a stack, and zeros in the variables |
| [`software/link.ld`](software/link.ld) | Which part of the program goes to which address |
| `software/program.elf` | The program, compiled |

## Look at the block design

Open [`vivado/23-microblaze-v.xpr`](vivado). In *Sources*, double-click **system**. Then:

1. Click a block and look at its settings with a double-click.
2. Open the **Address Editor** tab. Find the two addresses that `main.c` uses.
3. Press **F6** (*Validate Design*). Do this after every change. It checks clocks, resets and widths.

## Draw it yourself

This is the skill to take away, and it takes ten minutes. It is an exercise in drawing: compare the result with **system**, which stays the design that is built and simulated.

1. **Flow Navigator** → **Create Block Design**. Call it `my_system`.
2. Press **+**, search for *MicroBlaze V*, add it.
3. A green bar appears. Click **Run Block Automation**: 32 KB of local memory, debug enabled, and a *New External Port* as the clock.
4. Press **+** and add **AXI UART Lite**. Double-click it and set 115200 baud.
5. Right-click an empty place → **Add Module** → `axi_panel`. A Verilog module can be a block, without packaging.
6. Click **Run Connection Automation** and tick everything. The bus and the reset appear.
7. Right-click a free pin, such as `leds`, and choose **Make External**.
8. In the Address Editor, set the addresses of the table above. Press **F6**.
9. In *Sources*, right-click the drawing → **Create HDL Wrapper**. That is a Verilog file with your drawing inside.

To put a drawing like this on a board, three things are still missing: the wrapper must be the top module (right-click → **Set as Top**), a constraints file must give a pin to every port of the wrapper, under
exactly its name (Vivado calls them `leds_0` and so on), and the processor needs a program (**Tools** → **Associate ELF Files**). For **system** all three are done, with `soc_board.v` in the place of the wrapper: look at them there.

## Simulate

Run the simulation as always. The testbench plays a person at a terminal. It moves switches and measures the brightness of the LEDs, types `-`, and measures again. Meanwhile it listens to
the first letters that the program sends. Allow ten minutes: Vivado first generates every block, and then every wire inside the processor is calculated.

This is why the panel had its own test in lesson 21. Test each part alone, where a test takes seconds. Keep the test of the whole system short, and let it check only that the parts fit together.

**Find the bug:** make `sim_bug` active. The LEDs stay dark and the terminal silent.

<details><summary>Answer</summary>

The reset has the wrong polarity: `resetn` is active **low**, but it is connected straight to a button that is 0 when nobody presses it. So the whole system
sits in reset for ever. When a processor does nothing at all, look at the clock and the reset before you look at the software.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `soc_board` | 2013 | 1912 | 8 | 0 | +1.36 ns | 116 MHz | passed |
<!-- results:end -->

The bitstream already contains the program, because the project knows which memory `program.elf` belongs to (**Tools** → **Associate ELF Files**).

**On a board:** program it and open a serial terminal with 115200 baud, 8 data bits, no parity. Press the reset button, and it says `Panel 50414E4C`. The number is the `ID` register, read over the bus.

## Change the program

```text
cd software
python build.py
```

This needs [Python](https://www.python.org), version 3.8 or later. `build.py` finds the RISC-V compiler that comes with the Vivado installation. Then generate the bitstream again. Vivado only replaces the contents of the memory, so
synthesis and routing do not run a second time.

Larger programs are usually written in **Vitis**, AMD's software tool, with ready-made drivers. Here you see everything that such a tool does behind your back: about 70 lines.

## Asking, or being called?

`main.c` asks the UART and the button again and again: "anything new?" This is called **polling**. It is simple, and fine while the loop is short. But as soon as one job in the loop takes long, everything else waits.
The other way is an **interrupt**: a peripheral raises a wire, the processor drops what it is doing, runs a short function (the *handler*), and goes back. AXI UART Lite has such a wire, `interrupt`, and MicroBlaze V has one input for it.
With several sources, the block *AXI Interrupt Controller* goes in between. The software must tell the processor where the handler is (register `mtvec`) and switch interrupts on (`mie` and `mstatus`), and the handler must end with the
instruction `mret`. Exercise 4 shows why people take that trouble.

## MicroBlaze V or the processor of project A?

[Project A](../../6-projects/a-riscv-processor) builds a RISC-V processor from nothing. Do that to *understand* one. Take MicroBlaze V for a product: it is tested, has a debugger, caches and interrupts, and
all of AMD's software supports it.

## Try it yourself

1. Print the number of button presses in place of the word "Button".
2. Add an **AXI Timer** from the catalog and let an LED blink exactly once a second.
3. Print the brightness as a decimal number, with `/ 10` and `% 10`. How much longer is the program? Then give the processor a hardware multiplier and divider (double-click it) and change `-march=rv32i` in `build.py` to `rv32im`.
   What does that cost in LUTs, and what does it save in the program?
4. Give the main loop a slow job: `for (volatile int i = 0; i < 3000; i++) { }`. Run `build.py` and the simulation again. Which checks fail, though no part is broken? Which of the jobs in the loop would you give to an interrupt?

**Next:** [24 · High-level synthesis](../24-high-level-synthesis)
