# Project A · A RISC-V processor

Build a processor, twice. First the simple way, one instruction per clock cycle. Then the way real ones work: a five-stage pipeline. It passes the
[official RISC-V instruction tests](https://github.com/riscv-software-src/riscv-tests) and runs programs written in C.

**You need:** Levels 1 and 2, and [lesson 14](../../3-vivado-in-depth/14-timing-closure) for the reason behind the pipeline.

```text
Hello from RISC-V!
Primes: 2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 53 59
```

This is the output of [`main.c`](software/main.c), compiled with GCC and run on the hardware you are about to build.

## Part 1: one instruction, one cycle

A processor repeats four steps for ever: fetch an instruction, read registers, calculate, write a register. **RV32I** is the smallest RISC-V instruction set. It has
about 40 instructions in a handful of formats, and the fields are always in the same place:

```text
 31      25 24  20 19  15 14 12 11   7 6     0
[ funct7 ][ rs2 ][ rs1 ][ f3  ][ rd  ][opcode]      add x5, x6, x7
```

Read the files in this order:

| File | What it does |
|---|---|
| [`rv32_decode.sv`](rtl/rv32_decode.sv) | Takes an instruction apart |
| [`rv32_alu.sv`](rtl/rv32_alu.sv), [`rv32_branch.sv`](rtl/rv32_branch.sv) | Calculate and compare |
| [`rv32_store_align.sv`](rtl/rv32_store_align.sv), [`rv32_load_align.sv`](rtl/rv32_load_align.sv) | Single bytes in a 32-bit memory |
| [`rv32_single.sv`](rtl/rv32_single.sv) | Puts it all together, in about 90 lines |

It works, but the clock must wait for the slowest instruction: a load goes through the instruction memory, the registers, the ALU, the data memory and back to the registers, all in one cycle.

## Part 2: the assembly line

[`rv32_pipeline.sv`](rtl/rv32_pipeline.sv) uses the same parts, with registers between them:

```mermaid
flowchart LR
    F[FETCH] --> D[DECODE] --> X[EXECUTE] --> M[MEMORY] --> W[WRITE]
    M -. forward .-> X
    W -. forward .-> X
    X -. "branch: flush" .-> F
```

Five instructions are in work at once. That brings three problems, each with its cure:

| Problem | Example | Cure |
|---|---|---|
| The result is not written yet | `add x5,..` then `sub ..,x5` | **Forwarding**: take it from a later stage |
| A load has not even arrived | `lw x5,..` then `add ..,x5` | **Stall** until it is there, at most two cycles |
| A branch changes the way | `beq` taken | **Flush** the two instructions behind it |

## Simulate

Open [`vivado/a-riscv-processor.xpr`](vivado). There are three tests:

- **`compare_tb`** runs random programs on both processors and compares every single instruction. The simple one has no hazards, so it is the judge. The programs use only eight registers, so almost every
  instruction depends on the one before it.
- **`riscv_tests_tb`** runs the official tests on both. Two were left out, because they need optional features ([`build.py`](tests/build.py) says which and why).
- **`computer_tb`** switches on the whole computer and reads what the C program prints.

On the random programs the pipeline needs 1.25 cycles per instruction. The rest of the ideal 1.00 goes to stalls and flushes.

**Find the bug:** make `sim_bug` active and run `compare_tb`. Most instructions are right. What do the wrong ones have in common?

<details><summary>Answer</summary>

When MEMORY and WRITE both hold a new value for the same register, the newer one must win, and that is MEMORY. The buggy file has the two lines for the second operand the other way round.
It takes two writes to the same register right after one another to see it.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `computer` | 961 | 492 | 4 | 0 | +0.32 ns | 103 MHz | passed |
| `speed_single` | 1112 | 45 | 0 | 0 | -5.16 ns | 66 MHz | **failed** |
| `speed_pipeline` | 897 | 341 | 4 | 0 | +0.21 ns | 102 MHz | passed |
<!-- results:end -->

The pipeline reaches the 100 MHz of the board. The simple version does not come close, because one instruction must pass through the whole machine in one cycle. The price of the pipeline is a few hundred flip-flops, and less than
two cycles per instruction in place of exactly one, so it is ahead by less than the clock alone suggests.

It did not pass at first. The slowest path went from the block RAM straight through the ALU, whenever a loaded value was used at once. Now such a value waits for a register, which costs one more cycle, but only in that case.
Almost every fast processor makes this trade.

`computer` is the complete machine for the board: processor, 16 KB of memory, serial port, LEDs and switches.

## Write your own program

You need no extra download: Vivado's installer brings a RISC-V compiler.

1. Change [`software/main.c`](software/main.c).
2. Run `python software/build.py`. It writes `program.mem`, and a listing in which you can see the instructions the compiler chose.
3. Simulate or build again. The memory takes the new program with it.

In [`computer.sv`](rtl/computer.sv) you see how a program reaches the outside world: some *addresses* are not memory but devices.

## Try it yourself

1. How many cycles does `computer_tb` need for the primes? Look at the listing and make it faster in C first.
2. Most time goes into dividing, since RV32I has no divide instruction. Add the `mul` instruction with a DSP block (the "M" extension).
3. Guess that a branch going *backwards* is taken, since it is probably a loop. How many cycles per instruction do you get now?
4. Find the slowest path of the pipeline. Which stage is it in, and what would you split?

**Next:** [Project B · Snake](../b-snake)

---

The program in `tests/riscv_tests.mem` is built from the official tests, © The Regents of the University of California, under [their licence](tests/LICENSE.riscv-tests).
