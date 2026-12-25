# 02 · Calculator ALU

One circuit, eight operations, and buttons to choose between them. You will learn `case`, the
most common beginner mistake in Verilog (the accidental latch), and how to test *everything*.

**Before this:** [01 · Adders](../01-adders)

## The idea

An ALU does not decide what to calculate and then calculate it. All eight answers exist at
the same time, and a multiplexer picks one:

```mermaid
flowchart LR
    ab[a, b] --> add[ADD] & sub[SUBTRACT] & more[...] & ones[COUNT_ONES]
    add & sub & more & ones --> mux{choose} --> result
    op[op] --> mux
```

| Buttons L U R | Operation | Result |
|---|---|---|
| 0 0 0 | ADD | `a + b`; carry if above 255 |
| 0 0 1 | SUBTRACT | `a - b`; carry if below 0 |
| 0 1 0 | SMALLER | the smaller number |
| 0 1 1 | LARGER | the larger number |
| 1 0 0 | DIFFERENCE | distance between them |
| 1 0 1 | AVERAGE | halfway, rounded down |
| 1 1 0 | MIRROR | the bits of `a` in reverse |
| 1 1 1 | COUNT_ONES | how many bits of `a` are 1 |

On the board, `a` is the right-hand eight switches and `b` the left-hand eight. The result is on
`led[7:0]`, `led[15]` is the carry, and `led[14]` lights when the result is zero.

## The design

[`calculator_alu.v`](rtl/calculator_alu.v) has two ideas to take with you.

**Keep the extra bit.** Adding two 8-bit numbers can need nine bits, so `total` is 9 bits wide.
With 8, the carry would vanish without any warning. `minus` is also 9 bits, and its top bit says
which number was larger, so SMALLER and LARGER need no subtractor of their own. DIFFERENCE needs one
more, `b - a`, for when `b` is the larger number.

**Give every output a value on every path.** The `always` block starts with:

```verilog
result = 8'd0;
carry  = 1'b0;
```

Without the second line, what should `carry` be during MIRROR? Verilog's answer is "whatever
it was before". Remembering needs memory, so Vivado builds a **latch**. The circuit now depends
on its past, which is almost never what you meant.

## Reading the code

- **`reg` does not mean register.** It only means "this gets its value inside an `always` block".
  Here every `reg` becomes plain logic. Real registers come in the next lesson, with a clock.
- **`always @(*)`** means: when any input changes, work this out again. Use `=` here. If two lines
  give a value to the same output, the last one wins. That is why the defaults come first.
- **`case (op)`** picks the one line whose label equals `op`.
- **`8'd0`** is 8 bits wide, decimal, value 0. In the same way `3'b101` is binary and `8'hFF` is
  hexadecimal.
- **`{carry, result}`** puts wires side by side: 1 bit and 8 bits make 9. `total[8:1]` takes some of
  them out again.

There is more in [Verilog on one page](../../docs/verilog.md).

## Numbers below zero

This ALU knows no negative numbers. But wires do not know what they mean, and the same eight bits can
be read in two ways:

| Bits | As unsigned | As signed |
|---|---:|---:|
| `0000_0001` | 1 | 1 |
| `0111_1111` | 127 | 127 |
| `1000_0000` | 128 | -128 |
| `1111_1111` | 255 | -1 |

In a signed number the top bit counts as -128 instead of +128. This is **two's complement**, and its
charm is that `+` and `-` need no change at all: 255 + 1 and -1 + 1 both give `0000_0000`.

Comparing, shifting right and making a number wider *do* need to know. Verilog treats wires as
unsigned until you say otherwise with `signed`, or with `$signed(a)` for one use:

| With `a = 8'hFF` | Unsigned | Signed |
|---|---|---|
| `a > 1` | true: 255 > 1 | false: -1 < 1 |
| Shift right by 1 | `a >> 1` is 127 | `$signed(a) >>> 1` is -1 |
| Copy into 16 bits | `16'h00FF` | `16'hFFFF` |

> **The trap:** if one side of a comparison is unsigned, Verilog treats *both* as unsigned, without a
> warning. `8'd1` is unsigned too. Write a plain `1`, or `8'sd1`.

## Simulate

Open [`vivado/02-calculator-alu.xpr`](vivado) and run the simulation. The testbench tries every
operation on every pair of numbers: 524,288 cases, in a few seconds. When you *can* test
everything, do. It also checks that each switch, button and LED of `calculator_board` is wired to the
right place.

Notice two things in [`calculator_alu_tb.v`](tb/calculator_alu_tb.v):

- It works out the answers **a different way**, with whole numbers and `if`. Copying the
  design's formulas would copy its mistakes.
- The operation changes fastest. A latch only shows when the *previous* operation left
  something behind, so the order of a test matters.

**Find the bug:** make `sim_bug` active and look at which operations fail.

<details><summary>Answer</summary>

The default for `carry` is missing. After a SUBTRACT that goes below 0, `carry` stays 1 for the
operations that follow.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `calculator_board` | 77 | 0 | 0 | 0 | – | – | passed |
<!-- results:end -->

There is no clock here, so there is no slack to report. To see Vivado complain about a latch,
delete the line `carry = 1'b0;`, run synthesis and search the messages for *inferring latch*. This
course's checks also fail any design that contains one.

## Try it yourself

1. Replace AVERAGE with one that rounds up. Change the testbench first and watch it fail.
2. Add a fourth button and eight more operations. Copy the line for the button from the
   [list of all pins](../../common/constraints/basys3_all_pins.xdc) into `basys3.xdc` and remove the
   `#`: Vivado makes no bitstream while a port has no pin. What happens to the LUT count?
3. Replace the `case` with nested `? :`. Compare the size after synthesis.
4. Make SMALLER compare signed numbers, so that `8'hFF` (-1) is smaller than 1. Change the test first:
   there, `$signed(a)` is a whole number from -128 to 127. What happens if you write `$signed` on one
   side only?

**Next:** [03 · Registers and clock enables](../03-registers-and-clock-enables)
