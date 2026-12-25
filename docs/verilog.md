# The Verilog you need

This page collects the Verilog of Levels 1 and 2, with small examples. You do not have to read it first. Do
[lesson 00](../1-foundations/00-switches-to-leds), and come back whenever a line of code puzzles you. The numbers in brackets say which lesson
uses each thing first.

One idea explains most of the rest: **Verilog describes a circuit; it does not run**. Every `assign`, `always` block and module exists as hardware,
and all of them work at the same time. The order of the blocks in a file means nothing.

## Modules and ports (00)

A **module** is a box with named pins. Everything you build is a module.

```verilog
module half_adder (
    input  wire a, b,
    output wire sum, carry
);
    assign sum   = a ^ b;     // XOR
    assign carry = a & b;     // AND
endmodule
```

To use a module inside another one, make an **instance** of it. Each instance is its own copy of the circuit. Connect the pins by name, not by order:

```verilog
wire x, y, total, over;
half_adder u_first (.a(x), .b(y), .sum(total), .carry(over));   // .pin of the module (wire out here)
```

Lesson 01 also uses ready-made gates, such as `xor (sum, a, b);`. There the output comes first.

## wire and reg (00, 01)

| | Gets its value from | Use it for |
|---|---|---|
| `wire` | `assign`, or an output of an instance | Connections |
| `reg` | An `always` or `initial` block | Anything you set inside such a block |

**A `reg` is not always a register.** It only means "set inside a block". What you get in the chip depends on the block: `always @(*)` gives plain
logic, `always @(posedge clk)` gives registers.

## Numbers and widths (00)

A number is written as *width* `'` *base* *digits*. The bases are `b` (binary), `d` (decimal) and `h` (hexadecimal).

```verilog
wire [3:0]  five  = 4'b0101;
wire [7:0]  top   = 8'hFF;             // 255
wire [21:0] steps = 22'd2_500_000;     // the _ is only there for your eyes
```

In simulation a bit can also be `x` (unknown) or `z` (not driven). A red line in the waveform is an `x`: usually something was never given a value.

The result of a sum is cut to the width of the place where you store it, and simulation does not tell you:

```verilog
wire [7:0] a = 8'd200, b = 8'd100;
wire [7:0] cut  = a + b;               // 44: the ninth bit is lost
wire [8:0] full = a + b;               // 300
wire [7:0] average = full[8:1];        // 150: dropping the lowest bit halves a number
```

## Groups of bits (00 to 06)

```verilog
wire [7:0]  v = 8'b1010_0110;
wire        one_bit = v[7];            // 1
wire [3:0]  part    = v[3:0];          // 0110
wire [7:0]  joined  = {v[3:0], v[7:4]};    // { } joins: 0110_1010       (01)
wire [7:0]  same    = {8{v[0]}};           // {N{ }} repeats: 0000_0000  (03)
wire [1:0]  digit   = 2'd1;
wire [3:0]  nibble  = v[4*digit +: 4];     // 4 bits, from bit 4 up: 1010  (05)
```

Use `+:` when the position changes. `v[4*digit+3 : 4*digit]` is not allowed, because Verilog wants both ends to be constants.

## Operators

| Group | Operators | Note |
|---|---|---|
| Bit by bit | `~ & \| ^` | Eight bits in, eight bits out |
| True or false | `! && \|\|` | One bit out |
| **Reduction** | `&v` `\|v` `^v` | One operand: all ones? any one? an odd number of ones? (00, 06) |
| Compare | `== != < <= > >=` | One bit out |
| Calculate | `+ - * << >>` | A shift by a constant is only wiring. `/` and `%` are large and slow as hardware |
| Choose | `yes ? a : b` | A multiplexer (02) |

## Logic with always @(*) (02)

`assign` is good for one line. For choices, `always @(*)` is easier to read. The `*` means: work it out again when any input changes.
Inside, use `=`, which takes effect at once, line by line.

```verilog
module chooser (
    input  wire       enable,
    input  wire [1:0] choice,
    input  wire [3:0] a, b,
    output reg  [3:0] y
);
    always @(*) begin
        y = 4'd0;                      // the value if nothing below changes it
        if (enable)
            case (choice)
                2'd0:    y = a;
                2'd1:    y = b;
                default: y = a ^ b;    // everything not named above
            endcase
    end
endmodule
```

> **Rule:** give every output a value at the top of the block. If one path leaves an output without a value, the circuit has to remember the old
> one, and you get a latch. [Lesson 02](../1-foundations/02-calculator-alu) shows what that does.

## Registers with always @(posedge clk) (01, 03)

This block does something at one moment only: when the clock goes from 0 to 1. Everything you set in it becomes a register. If nothing sets it, it keeps its
value, and here that is what you want.

```verilog
module counter #(parameter WIDTH = 4) (
    input  wire             clk, rst, enable,
    output reg  [WIDTH-1:0] count
);
    always @(posedge clk) begin
        if (rst)         count <= {WIDTH{1'b0}};
        else if (enable) count <= count + 1'b1;
    end
endmodule
```

Use `<=` here. All the right-hand sides are read first, and then all registers change together. That is how two registers can swap:

```verilog
reg clk = 0, a = 1, b = 0;     // the values at power-up
always @(posedge clk) begin
    a <= b;
    b <= a;                    // the old a, so they really swap
end
```

With `=`, the first line would change `a` at once, the second would copy it back, and both would end up equal. So the rule is: `=` in
`always @(*)`, `<=` in `always @(posedge clk)`, and set each signal in one block only.

## Parameters and generate (01)

A **parameter** is a number that you can change for each instance. A `localparam` (02) is a name for a constant that nobody outside can change.
`$clog2(N)` (03) gives the number of bits needed to count `N` things from zero.
**generate** makes hardware in a loop. It runs while Vivado reads your code, not in the chip:

```verilog
module counter_row #(parameter HOW_MANY = 3) (
    input  wire                  clk, rst,
    input  wire [HOW_MANY-1:0]   enable,
    output wire [4*HOW_MANY-1:0] counts
);
    genvar i;
    generate for (i = 0; i < HOW_MANY; i = i + 1) begin : one
        counter #(.WIDTH(4)) u_counter (.clk(clk), .rst(rst), .enable(enable[i]), .count(counts[4*i +: 4]));
    end endgenerate
endmodule
```

A `for` loop inside `always @(*)` (05) is similar. It does not take time; Vivado unrolls it into logic, one copy per round.

## Memories (08)

The first range is the width of a word, the second is how many words there are.

```verilog
module squares_rom (
    input  wire       clk,
    input  wire [3:0] address,
    output reg  [7:0] square
);
    reg [7:0] table_of_squares [0:15];                       // 16 words of 8 bits
    initial $readmemh("squares.mem", table_of_squares);      // one hexadecimal word per line
    always @(posedge clk) square <= table_of_squares[address];
endmodule
```

Add the `.mem` file to the project like any other source. If Vivado cannot find it, you get a warning and a memory without your data.

## Signed numbers (11)

Bits have no sign; you decide how to read them. The four bits `1110` are 14, or -2 if the signal is `signed`:

```verilog
wire        [3:0] plain  = 4'b1110;
wire signed [3:0] number = 4'b1110;
wire test_1 = (plain  < 4'd3);         // 0: 14 is not smaller than 3
wire test_2 = (number < 4'sd3);        // 1: -2 is; the s makes the constant signed
wire test_3 = (number < 4'd3);         // 0: one unsigned part makes the whole comparison unsigned
wire signed [4:0] wider = $signed({1'b0, plain});    // +14: add a zero in front before you call it signed
```

`test_3` is a famous trap. Keep a calculation all signed or all unsigned. The shift `>>>` (20) keeps the sign; `>>` fills with zeros.

## Only in testbenches

A testbench never goes into the chip, so it may use things that no hardware could do: waiting, printing, stopping.

```verilog
`timescale 1ns / 1ps                   // the unit of # is 1 ns
module counter_tb;
    reg        clk = 0, rst = 1, enable = 0;     // we drive the inputs: reg
    wire [3:0] count;                            // the design drives the outputs: wire
    integer    errors = 0;

    counter #(.WIDTH(4)) dut (.clk(clk), .rst(rst), .enable(enable), .count(count));
    always #5 clk = ~clk;                        // a 100 MHz clock

    task expect_count(input [3:0] want);         // a piece of test with a name (03)
        if (count !== want) begin
            $display("  count=%0d, expected %0d, at %0t", count, want, $time);
            errors = errors + 1;
        end
    endtask

    initial begin                                // runs once, from top to bottom
        repeat (2) @(negedge clk);               // change inputs away from the rising edge (03)
        rst = 0; enable = 1; repeat (5) @(negedge clk); expect_count(4'd5);
        enable = 0;          repeat (3) @(negedge clk); expect_count(4'd5);
        if (errors == 0) $display("PASS: counter_tb");
        else             $display("FAIL: counter_tb (%0d errors)", errors);
        $finish;                                 // stop the simulation
    end
endmodule
```

Compare with `===` and `!==`. If `count` is `x`, then `count != want` is also `x`, `if` treats that as false, and the test **passes a design that gives nothing**.
`!==` treats `x` as a value like any other, so the error is found.

## Common mistakes, and what Vivado says

*Linter* means **RTL Analysis** → **Run Linter**. The codes come from AMD's [list of rules](https://docs.amd.com/r/2025.2-English/ug901-vivado-synthesis/List-of-Linter-Rules).

| Mistake | What you see | Look for |
|---|---|---|
| An output without a value on some path | It remembers old values | Synthesis: *inferring latch for variable*. Linter: `INFER-1` |
| A `wire` set inside `always`, or `assign` to a `reg` | Does not compile | *procedural assignment to a non-register*, or *concurrent assignment to a non-net* |
| One signal set in two places | `x` where they disagree | Synthesis: *multi-driven net* |
| A name spelt wrong in a port connection | A new wire, 1 bit wide, connected to nothing | *undeclared symbol ..., assumed default net type 'wire'* |
| Port and signal of different widths | The top bits are lost or not driven | *width ... of port connection ... does not match port width* |
| A sum that does not fit | Wrong only for large numbers | Linter: `ASSIGN-1`, but only for three or more numbers. For `a + b`: nothing |
| Signed and unsigned mixed | Wrong only for negative numbers | Linter: `ASSIGN-2` for `+` and `*`. For `<`: nothing |
| `=` in a clocked block | May work in simulation and fail in the chip, or the other way round | Often nothing. Linter: `ASSIGN-11`, if `=` and `<=` for one signal follow each other |
| Forgot `begin`/`end` | Only the first line belongs to the `if` | Nothing. The indentation fools you |

So read the warnings after synthesis, at least once for each new design. Most are harmless, but the one that explains your bug is often there.

## From lesson 10: SystemVerilog

SystemVerilog is Verilog with improvements. Files that use it end in `.sv`. All of the above still works; these are the additions you will meet.

| You see | It means | From |
|---|---|---|
| `logic [7:0] a` | Replaces both `reg` and `wire`, as long as one thing drives it | 10 |
| `always_ff @(posedge clk)` | Like `always`, but the tools know that you want registers | 10 |
| `always_comb` | Like `always @(*)`, but the tools know that you want no latch | 14 |
| `'0`, `8'(x)` | Zeros at whatever width fits; `x` changed to 8 bits | 10 |
| `sync_fifo dut (.*);` | Connect every pin to the signal with the same name. `.clk, .rst` does it for single pins | 10 |
| `logic [7:0] mem [16]`, `i++` | Short for `mem [0:15]` and `i = i + 1` | 10 |
| `byte q[$]` | A list that can grow, called a *queue*. Testbenches only | 10 |
| `assert property (...)` | A rule that must hold on every clock edge | 10 |
| `covergroup` | Counts which situations your test really reached | 10 |
| `typedef enum logic [1:0] {IDLE, RUN} state_t;` | A type with named values, good for state machines | 18 |
| `package`, `struct` | Definitions shared between files; several signals under one name | 27, [A](../6-projects/a-riscv-processor) |
| `interface`, `class` | Bundles of wires and test objects, the base of UVM | [C](../6-projects/c-uvm-fifo) |

**Next:** back to the [lessons](../README.md#the-lessons), or look up a word in the [glossary](glossary.md).
