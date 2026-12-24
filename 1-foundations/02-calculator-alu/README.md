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

## The design

[`calculator_alu.v`](rtl/calculator_alu.v) has two ideas to take with you.

**Keep the extra bit.** Adding two 8-bit numbers can need nine bits, so `total` is 9 bits wide.
With 8, the carry would vanish without any warning. `minus` is also 9 bits, and its top bit says
which number was larger, so SMALLER, LARGER and DIFFERENCE can all reuse one subtractor.

**Give every output a value on every path.** The `always` block starts with:

```verilog
result = 8'd0;
carry  = 1'b0;
```

Without the second line, what should `carry` be during MIRROR? Verilog's answer is "whatever
it was before". Remembering needs memory, so Vivado builds a **latch**. The circuit now depends
on its past, which is almost never what you meant.

## Simulate

Open [`vivado/02-calculator-alu.xpr`](vivado) and run the simulation. The testbench tries every
operation on every pair of numbers: 524,288 cases, in a few seconds. When you *can* test
everything, do.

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
2. Add a fourth button and eight more operations. What happens to the LUT count?
3. Replace the `case` with nested `? :`. Compare the size after synthesis.

**Next:** [03 · Registers and clock enables](../03-registers-and-clock-enables)
