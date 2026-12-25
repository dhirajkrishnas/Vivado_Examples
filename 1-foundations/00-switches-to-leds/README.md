# 00 · Switches to LEDs

Sixteen switches, sixteen LEDs, one line of Verilog. The design is tiny on purpose: this
lesson is about Vivado itself. You will take it through every step once, slowly, and every
later lesson uses the same steps.

**You need:** [Vivado installed](../../docs/setup.md). No board and no Verilog knowledge.

## The idea

A processor runs instructions one after another. An FPGA does not run anything: it is a chip
full of small circuits and wires that you connect the way you want. Verilog describes the
circuit, and Vivado works out how to build it from the parts in the chip.

```mermaid
flowchart LR
    V[Verilog<br/>what you want] --> S[Synthesis<br/>which parts] --> P[Implementation<br/>where they go] --> B[Bitstream<br/>loads the chip]
    V --> T[Simulation<br/>does it work?]
```

## What is inside the chip

An FPGA is mostly four things, repeated thousands of times:

- A **LUT** (look-up table) is a tiny memory with six inputs and one output. It holds the answer for
  each of the 64 input combinations, so one LUT can be *any* logic with up to six inputs.
- A **flip-flop** remembers one bit, and changes only when a clock ticks. This course also calls it a
  **register**, above all when several work together to hold a number.
- **Routing** is wires with switches between them. It takes signals from one part to the next.
- **Pins** connect the chip to the board. Each has a small buffer to drive the signal in or out.

Loading the bitstream fills the LUTs and sets the switches. That is all "programming" an FPGA means.

The chip on the Basys 3 has about 20,000 LUTs and twice as many flip-flops, and also ready-made
blocks for memory and for multiplying. Every lesson shows a table of how many it uses.

New word? Look in the [glossary](../../docs/glossary.md). New symbol in the code? Look in
[Verilog on one page](../../docs/verilog.md).

## The design

[`rtl/switches_to_leds.v`](rtl/switches_to_leds.v)

```verilog
module switches_to_leds (
    input  wire [15:0] sw,
    output wire [15:0] led
);
    assign led = sw;
endmodule
```

- A **module** is a box with named pins. This one has 16 inputs and 16 outputs.
- `[15:0]` makes a group of 16 wires, numbered 15 down to 0.
- `assign` connects. It is not a command that runs once: `led` *always* equals `sw`.

## 1. Open the project

Double-click [`vivado/00-switches-to-leds.xpr`](vivado). The left column, the **Flow
Navigator**, lists the steps from top to bottom. In **Sources**, open these folders:

- *Design Sources*: the Verilog above
- *Constraints*: [`basys3.xdc`](constraints/basys3.xdc), which says which chip pin each port uses
- *Simulation Sources*: the testbench, in two sets named `sim_1` and `sim_bug`

## 2. Simulate

Flow Navigator → **Run Simulation** → **Run Behavioral Simulation**.

The Tcl Console at the bottom prints:

```text
PASS: switches_to_leds_tb (16 patterns)
```

Above it are the waveforms. If you see the code of the testbench there, click the other tab: Vivado
likes to show the line where the simulation stopped. Click **Zoom Fit** and you will see one switch
after another turn on, with its LED following at once.

The [testbench](tb/switches_to_leds_tb.v) is also Verilog, but it is never put in the chip. It
drives the switches, looks at the LEDs, and reports what it finds. Read it now: every
testbench in this course has the same shape.

## 3. Find the bug

In *Simulation Sources*, right-click **`sim_bug`** → **Make Active**, and run the simulation
again. The same test now fails:

```text
  sw=0000000001000000 gave led=0000000011000000
  sw=0000000010000000 gave led=0000000000000000
FAIL: switches_to_leds_tb (2 errors)
```

Work out what is wrong from those two lines *before* you open `bug/switches_to_leds.v`.
Every lesson has a planted bug like this one.

<details><summary>Answer</summary>

Switch 6 lights LEDs 6 and 7, and switch 7 lights nothing: LED 7 is wired to switch 6. A test
that turned on all the switches at once would have missed it.
</details>

Make `sim_1` active again when you are done.

## 4. Build

**Run Synthesis**, and when it finishes, choose **Open Synthesized Design** →
**Schematic**. You will find 16 input buffers, 16 output buffers and wires. There is no logic,
because the design does not need any.

Then **Generate Bitstream**. This runs implementation first: every part gets a place in the chip and every wire
a route. Open the implemented design and look at the **Device** view to see where they went.

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `switches_to_leds` | 0 | 0 | 0 | 0 | – | – | passed |
<!-- results:end -->

Zero of everything is right here: the design is only wires.

After routing, each project also runs this course's own [build checks](../../docs/build-checks.md).
Look for `ALL CHECKS PASSED` in the log of `impl_1`.

## 5. On a board

If you have a Basys 3: connect it, turn it on, then **Open Hardware Manager** → **Open
Target** → **Auto Connect** → **Program Device**. *This course was tested in simulation and
through a full build, but not on a real board.*

## Try it yourself

1. Make the LEDs show the opposite of the switches. Which part of the testbench must change?
2. Reverse the order, so the leftmost switch controls the rightmost LED.
3. Light `led[0]` only when *all* switches are on. Change the line to
   `assign led = {sw[15:1], &sw};`, where `&sw` means "every bit of `sw` is 1". The test must change
   too. Look at the schematic again: how many LUTs does it need, and why? (Do not *add* a second
   `assign` for `led[0]`. Then two circuits would drive the same wire.)

**Next:** [01 · Adders](../01-adders)
