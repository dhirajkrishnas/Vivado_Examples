# 21 · AXI4-Lite peripheral

How does a processor switch on an LED? It writes a number to an address. Between the two sits a **bus**, and in the world of Vivado that bus is AXI. In this lesson you build a
peripheral with registers and pack it as an **IP block**, ready to be dropped into any system.

**Before this:** [20 · FIR filter](../20-fir-filter)

## The idea

AXI is the valid/ready handshake you know from [lesson 09](../../2-building-blocks/09-uart), five times over:

| Channel | From | Carries |
|---|---|---|
| AW | processor | the address to write to |
| W | processor | the data, and which of its four bytes to write (`wstrb`) |
| B | peripheral | "done" |
| AR | processor | the address to read from |
| R | peripheral | the data |

There are only a few rules, but each has caught many people:

1. Something moves when `valid` and `ready` are both 1, and only then.
2. After raising `valid`, keep it up, and keep the data the same, until `ready` comes.
3. Do not wait for `ready` before you raise `valid`. The other side may be waiting for you.
4. The address and the data of a write may arrive in **either order**, or together. The answer comes after both.
5. No output may depend on an input in the same clock cycle: there is a register in between. Otherwise two blocks could form a loop, or one very long path.

![A write and a read](images/write.svg)

## The design

| File | What it does |
|---|---|
| [`axi_lite_slave.v`](../../common/rtl/axi_lite_slave.v) | All the bus rules, in one place. On its other side: "write this there" and "what is here?" |
| [`axi_panel.v`](rtl/axi_panel.v) | Five registers for the LEDs, their brightness, the switches and a button |

The list of registers at the top of `axi_panel.v` is called a **register map**. It is the contract between hardware and software. Write it before you write either.

## Simulate

Open [`vivado/21-axi4-lite-peripheral.xpr`](vivado). The testbench plays an awkward processor: random pauses, address first,
data first, answers collected late, new requests before the old ones are answered. Meanwhile it checks the rules in every clock cycle.

**Find the bug:** make `sim_bug` active. One write is never answered. Much later, the brightness does not change either, though that write *was* answered. What was special about the first one?

<details><summary>Answer</summary>

The data came before the address, and the buggy version drops it. (It also drops data that comes in the same cycle.) The address stays behind and waits, so from then on each write goes to the address of the
write *before* it. As long as all of them go to `LEDS`, nobody notices. Then the brightness lands in `LEDS`. A processor that always sends the address first never finds this bug, until somebody connects a different one.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `axi_panel` | 64 | 163 | 0 | 0 | +5.71 ns | 233 MHz | passed |
<!-- results:end -->

## Pack it as IP

With a mouse: **Tools** → **Create and Package New IP** → *Package your current project*. Vivado recognises the AXI port by the names of its signals.
Look through the tabs and finish with **Package IP**.

As a script: [`tcl/package_ip.tcl`](tcl/package_ip.tcl) does the same and puts the result into `tcl/output/ip`.

To use the block in another project:

1. **Settings** → **IP** → **Repository** → **+**, and choose the folder with the packaged IP. **OK**.
2. In a block design, press **+** and search for *LEDs, switches* (or for the name you gave it). It is now in the list, next to AMD's own blocks.

Inside a single project there is a shortcut. [Lesson 23](../23-microblaze-v) puts the Verilog module straight into the drawing, without packaging.

## Try it yourself

1. Add a register that makes the LEDs blink by themselves. How does the software know that it is there? (Look at the `ID` register.)
2. Reading `PRESSES` clears it. What goes wrong if two programs read it? Change it so that writing a 1 clears it.
3. Answer writes to unknown addresses with `bresp = 2'b10` (*slave error*), and test it.

**Next:** [22 · AXI4-Stream](../22-axi4-stream)
