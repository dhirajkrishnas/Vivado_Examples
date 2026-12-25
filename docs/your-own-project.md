# Your own project, from an empty folder

In the lessons, the project is ready when you open it. Here you start with nothing and do every step yourself: create the project, write the design
and the test, choose the pins, and build. You need this once, and then for everything you ever invent.

**Before this:** [02 · Calculator ALU](../1-foundations/02-calculator-alu). Keep [The Verilog you need](verilog.md) open next to you.

## What you will build

A controller for the pump of a water tank. Three floats sit in the tank: `wet[0]` near the bottom, `wet[1]` in the middle, `wet[2]` at the top.
Each one is 1 when it is under water. There is also a switch, `fill`, for a person who wants more water.

| Output | Rule |
|---|---|
| `fault` | 1 if the floats say something impossible: a float is wet while one below it is dry |
| `level` (2 bits) | How many floats are wet, 0 to 3. During a fault: 0 |
| `pump` | Never on during a fault or when the tank is full. On when all floats are dry. In between, on only if `fill` is 1 |

For example, `wet = 011` with `fill = 1` gives level 2, pump on and no fault. `wet = 100` is a fault, so level 0 and pump off.

## 1. Create the project

1. Start Vivado and click **Create Project** → **Next**.
2. Name it `water_tank`, and choose a short folder without spaces, such as `C:/fpga`. Leave **Create project subdirectory** on.
3. Choose **RTL Project**, and tick **Do not specify sources at this time**.
4. On the *Default Part* page, stay on the **Parts** tab, type `xc7a35tcpg236-1` in the search box and select it. This is the chip on the Basys 3.
5. **Finish**.

## 2. Write the design

1. Flow Navigator → **Add Sources** → **Add or create design sources** → **Next** → **Create File**. Type Verilog, name `water_tank`.
2. After **Finish**, Vivado offers to write the port list for you (*Define Module*). Skip it with **OK** and **Yes**.
3. Open `water_tank.v` from the *Sources* window, delete what is there, and begin with this:

```verilog
module water_tank (
    input  wire [2:0] wet,      // 1 = under water; wet[0] is the lowest float
    input  wire       fill,     // a person asks for more water
    output reg  [1:0] level,
    output reg        fault,
    output wire       pump
);
    // Your design goes here.
endmodule
```

Write the rest yourself, and save it with **Ctrl+S**. A `case` on `wet` is a good start: only four of its eight values are possible in a real tank.

<details><summary>One solution</summary>

```verilog
    always @(*) begin
        level = 2'd0;
        fault = 1'b0;
        case (wet)
            3'b000:  level = 2'd0;
            3'b001:  level = 2'd1;
            3'b011:  level = 2'd2;
            3'b111:  level = 2'd3;
            default: fault = 1'b1;
        endcase
    end

    wire empty = (level == 2'd0);
    wire full  = (level == 2'd3);
    assign pump = !fault && !full && (empty || fill);
```
</details>

## 3. Test it

**Add Sources** → **Add or create simulation sources** → **Next** → **Create File**, name `water_tank_tb`. Start from this skeleton. It compiles, but it fails until
you fill in what you expect:

```verilog
`timescale 1ns / 1ps
module water_tank_tb;
    reg  [2:0] wet;
    reg        fill;
    wire [1:0] level;
    wire       fault, pump;
    reg  [1:0] want_level;
    reg        want_fault, want_pump;
    integer i, errors;

    water_tank dut (.wet(wet), .fill(fill), .level(level), .fault(fault), .pump(pump));

    initial begin
        errors = 0;
        for (i = 0; i < 16; i = i + 1) begin
            {fill, wet} = i[3:0];       // all 16 combinations of four bits
            #10;
            want_fault = 1'bx;          // Work these three out from the rules,
            want_level = 2'bxx;         // in a different way than your design does.
            want_pump  = 1'bx;
            if (fault !== want_fault || level !== want_level || pump !== want_pump) begin
                $display("  wet=%b fill=%b gave level=%0d fault=%b pump=%b", wet, fill, level, fault, pump);
                errors = errors + 1;
            end
        end
        if (errors == 0) $display("PASS: water_tank_tb (16 patterns)");
        else             $display("FAIL: water_tank_tb (%0d errors)", errors);
        $finish;
    end
endmodule
```

<details><summary>One solution for the middle part</summary>

The design compares patterns. The test counts, and looks at neighbours:

```verilog
            want_fault = (wet[1] && !wet[0]) || (wet[2] && !wet[1]);
            want_level = want_fault ? 0 : wet[0] + wet[1] + wet[2];
            if (want_fault || want_level == 3) want_pump = 0;
            else if (want_level == 0)          want_pump = 1;
            else                               want_pump = fill;
```
</details>

**Run Simulation** → **Run Behavioral Simulation**. If it says FAIL, the lines above tell you which patterns to think about.
When it says PASS, break the design on purpose, for instance by removing `!full &&`, and check that the test notices.
Then click **Relaunch Simulation** in the toolbar, which is quicker than starting again.

> **The simulation stops too early?** Vivado runs only the first 1000 ns by default. This test needs 160 ns, but the next one may need more, and then
> you see neither PASS nor FAIL. Click **Run All**, or set it for good in **Settings** → **Simulation** → *Simulation* tab: change
> `xsim.simulate.runtime` from `1000ns` to `all`. Then the testbench must end with `$finish`.

## 4. Look before you build

- **RTL Analysis** → **Open Elaborated Design** → **Schematic**. This is your Verilog as Vivado understood it, before it chooses parts from the chip. Find
  the `case`: it has become multiplexers or a small table. Right-click a block → **Go to Source** to see which line it came from.
- **RTL Analysis** → **Run Linter**. It reads your code for typical mistakes. To see one, delete the line `fault = 1'b0;`, save, and run it again. It should
  report `INFER-1`, a latch. Put the line back.

## 5. Choose the pins

So far, nobody told Vivado where `pump` is on the board. That is the job of the constraints file.

1. With the elaborated design open, choose **I/O Planning** in the layout list at the top right (or **Layout** → **I/O Planning**).
2. In the **I/O Ports** window at the bottom, open *All ports*. For each port, set **Package Pin** and **I/O Std**:

   | Port | Pin | On the board |
   |---|---|---|
   | `wet[0]`, `wet[1]`, `wet[2]` | V17, V16, W16 | The three switches on the right |
   | `fill` | R2 | The switch on the far left |
   | `level[0]`, `level[1]` | U16, E19 | The two LEDs on the right |
   | `fault` | P1 | The second LED from the left |
   | `pump` | L1 | The LED on the far left |

   The I/O Std is `LVCMOS33` for all of them, because these pins of the Basys 3 work at 3.3 V.
3. Press **Ctrl+S**. If Vivado warns that this makes other results out of date, that is fine. Then it asks for a file: create a new one named `basys3`.
4. Find `basys3.xdc` under *Constraints* and open it. Your clicks have become lines of text. Add two more at the end, which tell Vivado how the board powers
   its configuration pins:

```tcl
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
```

Next time you can write this file by hand: **Add Sources** → **Add or create constraints**. The pins that this course uses are in
[`basys3_all_pins.xdc`](../common/constraints/basys3_all_pins.xdc), ready to copy.

## 6. Build

Click **Generate Bitstream** and agree to run synthesis and implementation first. Meanwhile, guess the number of LUTs. Each LUT can
make any function of up to six inputs, and you have four inputs and four outputs.

<details><summary>Answer</summary>

At most four: one LUT per output is enough, because no output needs more than four inputs. **Open Implemented Design** →
**Report Utilization** shows what Vivado made of it.
</details>

If the bitstream fails with `NSTD-1` or `UCIO-1`, a port has no I/O standard or no pin. Go back to step 5. The result is
`water_tank.runs/impl_1/water_tank.bit`. If you have a board, load it as in [lesson 00](../1-foundations/00-switches-to-leds#5-on-a-board).

## 7. Keep it in Git

Vivado made a lot of files, and you wrote three. Put this in a file called `.gitignore` in the project folder:

```text
# Ignore everything, except this file, the project and the sources.
/*
!/.gitignore
!/water_tank.xpr
!/water_tank.srcs/
```

Commit the rest. Then clone it into another folder and open the `.xpr` there. If it still simulates, you forgot nothing. [Lesson 19](../3-vivado-in-depth/19-tcl-and-version-control) shows how to go further.

## Try it yourself

1. Add a fourth float. Change the testbench first. How many patterns are there now?
2. Real pumps should not switch on and off all the time: start when the tank is empty, and keep going until it is full. Why can this circuit not do that?
   Come back after [lesson 03](../1-foundations/03-registers-and-clock-enables).
3. Invent your own. Write the rules in a table first, then the test, then the design.

**Next:** [03 · Registers and clock enables](../1-foundations/03-registers-and-clock-enables)
