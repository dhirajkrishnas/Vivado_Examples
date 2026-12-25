# 10 · FIFO, assertions and coverage

A FIFO is a queue: first in, first out. It sits wherever one side is faster than the other for a while. It
is also small enough to verify *properly*, so this lesson moves to SystemVerilog and to three
ideas that verification engineers use every day.

**Before this:** [09 · UART](../09-uart)

## The idea

A memory, a write pointer and a read pointer. When the pointers are equal the FIFO is empty. But
when it is completely full, the write pointer has gone all the way round and they are equal *again*. The usual solution is one
**extra bit** on each pointer, which counts laps:

| Addresses | Lap bits | Meaning |
|---|---|---|
| equal | equal | empty |
| equal | different | full |

![Filling the FIFO](images/full.svg)

The design is in [`sync_fifo.sv`](../../common/rtl/sync_fifo.sv). It uses the valid/ready handshake
from lesson 09 on both sides.

## SystemVerilog in one table

SystemVerilog is Verilog with more in it. Everything you know still works. This is what is new here:

| You will see | It means |
|---|---|
| `logic` | Replaces `reg`, and also `wire` in most places. You no longer have to think about which one to use |
| `always_ff @(posedge clk)` | An `always` block that must become flip-flops. The tools warn you if it does not |
| `'0` | All bits 0, however wide the signal is |
| `logic [7:0] memory [DEPTH]` | An array of `DEPTH` words. Short for `[0:DEPTH-1]` |
| `sync_fifo dut (.*);` | Connects every port to the signal with the same name |
| `8'($urandom)` | A cast: makes the value 8 bits wide |
| `int`, `byte`, `bit` | Number types that cannot be `x` or `z`. Handy in a testbench |
| `byte unsigned model[$]` | A queue: a list that grows and shrinks, with `push_back`, `pop_front` and `size` |
| `covergroup` | A list of situations to count while the simulation runs |

Queues and covergroups are for testbenches only. More about the language is in the [Verilog notes](../../docs/verilog.md).

## Three ways to check it

**1. A scoreboard.** [`fifo_tb`](tb/fifo_tb.sv) runs a SystemVerilog queue beside the design and compares them in
every cycle. It works in phases (mostly writing, mostly reading, both at once). Evenly random traffic never stays full or
empty for long, and in a deep FIFO it hardly ever gets there. Most bugs live at those edges.

**2. Assertions.** [`fifo_checker.svh`](tb/fifo_checker.svh) states rules that must hold in every
cycle, such as "an offered word stays until somebody takes it":

```systemverilog
offer_is_kept: assert property (@(posedge clk) disable iff (rst)
    out_valid && !out_ready |=> out_valid && $stable(out_data)) else broken("withdrew an offered word");
```

A `bind` line attaches them to every FIFO in the simulation, without touching the design. A failed assertion only prints a
message, so `broken` also counts it, and the test looks at that number before it says PASS. The rules run in
`fifo_coverage_tb`; `fifo_tb` relies on its scoreboard alone.

**3. Functional coverage.** A test that passes only says something about what it *tried*.
[`fifo_coverage_tb`](tb/fifo_coverage_tb.sv) lists 20 situations (five kinds of fill level, from
empty to full, with and without reading and writing) and runs until it has seen them all:

```text
  functional coverage 100.0% after 231 cycles
PASS: fifo_coverage_tb
```

## Simulate

Open [`vivado/10-fifo-and-coverage.xpr`](vivado). Run `fifo_tb`, then set `fifo_coverage_tb` as top.

> **Vivado 2026.1 and later:** according to AMD's UG973, the free BASIC tier does not include the coverage report
> tool (`xcrg`), so the section on code coverage does not work there. `fifo_coverage_tb` asks for its coverage inside the simulation instead.
> It has only been tried with 2025.2.

**Find the bug:** make `sim_bug` active. The idea behind the bug is reasonable, which is why it is dangerous.

<details><summary>Answer</summary>

It accepts a word while full if somebody is reading in the same cycle. The counting works out, but
`in_ready` now depends on `out_ready` in the same cycle. The documented rule is "0 when full", and the
model holds the design to it. `fifo_coverage_tb` catches it too, with the rule `full_refuses`.
In a chain of such FIFOs, that path would also grow longer with every one, until timing fails.
</details>

## Code coverage

There is a second kind of coverage, and you do not have to write anything for it. **Code coverage** counts what the simulation
did with your source code:

| Kind | Question |
|---|---|
| Line (*statement*) | Did this line ever run? |
| Branch | Did this `if` go both ways? |
| Condition | Was each part of `a && b` both true and false? |
| Toggle | Did every bit go from 0 to 1 and back? |

1. Make `sim_1` active, with `fifo_tb` as top. In **Settings** → **Simulation** → the *Elaboration* tab, set `xsim.elaborate.coverage.name` to
   `fifo`, `xsim.elaborate.coverage.dir` to `cov`, and `xsim.elaborate.coverage.type` to `sbct`: one letter for each kind.
2. Close the simulation if one is open, and run it again.
3. While it is still open, type this in the Tcl Console. The report opens in your browser:

```tcl
write_xsim_coverage  -cov_db_dir cov -cov_db_name fifo
export_xsim_coverage -cov_db_dir cov -cov_db_name fifo -output_dir cov_report -open_html true
```

Click **Modules** at the top, and then `sync_fifo`. All four kinds are at 100%. Now set every `read_chance` in the test to 0, run it again and compare. The test still says
PASS, but the report shows that `if (pop)` went only one way and that `read_ptr` never moved. That is what code coverage is good at:
finding what you forgot. It cannot tell you that the answers were *right*, and it knows nothing about situations such as "full while reading". For that you need all three ways above.

## Measure

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `fifo_16` | 23 | 10 | 0 | 0 | +1.64 ns | 298 MHz | passed |
| `fifo_1024` | 282 | 22 | 0 | 0 | +0.17 ns | 207 MHz | passed |
<!-- results:end -->

Both use LUT RAM, because the oldest word must be visible without waiting for a clock edge. For the
large one that gets expensive: remember the table in [lesson 08](../08-memories).

## Try it yourself

1. Put a 16-byte FIFO into the UART echo of lesson 09 in place of the one-byte buffer. In that project, choose **Add Sources** and add
   `common/rtl/sync_fifo.sv`.
2. Add an `almost_full` output, with an assertion and a coverage bin for it.
3. Build a FIFO on block RAM. What has to change on the read side?

> `sync_fifo.sv` is in `common/rtl`, and project C uses it too. For exercise 2, change it, try it, and then undo it with `git restore common/rtl` in
> the main folder. The new port also needs a signal in every module that connects the FIFO with `.*`.

**Next:** [11 · VGA](../11-vga)
