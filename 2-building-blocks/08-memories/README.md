# 08 · Memories

The same memory, written three ways, can cost thousands of flip-flops or half of one block.
You will learn which memories the chip contains, how to write Verilog that fits them, and how to fill one from a file.

**Before this:** [07 · PWM](../07-pwm-dimming)

## The idea

| | Registers | LUT RAM | Block RAM |
|---|---|---|---|
| Made of | flip-flops | LUTs used as small memories | 50 dedicated blocks of 36 Kb |
| Reading | at once | at once | on the clock edge, one cycle later |
| Clear everything at once | yes | no | no |
| Good for | a few words | up to a few hundred bits per output | everything larger |

You do not choose by name. Vivado looks at **how your Verilog behaves** and picks the memory
that can do the same.

![Read latency](images/latency.svg)

The same address goes to both. LUT RAM answers in the same cycle; block RAM answers after the
next clock edge. Forgetting this one-cycle delay is the most common block RAM mistake.

## The design

Three versions of 512 words of 16 bits:

- [`ram_registers.v`](rtl/ram_registers.v) can be cleared by reset. Only flip-flops can do that.
- [`ram_lut.v`](rtl/ram_lut.v): no reset, and an unclocked read.
- [`ram_block.v`](rtl/ram_block.v): no reset, and a clocked read.

The board design, [`scrolling_message.v`](rtl/scrolling_message.v), uses two **ROMs**, memories that
are only read. `$readmemh` fills them from [`message.mem`](data/message.mem) and
[`font.mem`](data/font.mem) during synthesis, so you can change the text without touching the code. The test
[`scrolling_message_tb`](tb/scrolling_message_tb.v) reads the same two files and checks what the display shows.

## Simulate

Open [`vivado/08-memories.xpr`](vivado). [`rams_tb`](tb/rams_tb.v) writes and reads at random and
compares all three with a model. For half of the test it uses only 16 addresses, so that writing
and reading *the same word in the same cycle* happens often. Rare cases should be made common in a test.

**Find the bug:** make `sim_bug` active. Is it always wrong, or only sometimes?

<details><summary>Answer</summary>

One `=` where there should be `<=`. The write then happens before the read in the same cycle, so
a clash returns the new word instead of the old one. Only clashes go wrong.
</details>

## Compare

The **Design Runs** tab has a run for each of the three memories, as in [lesson 01](../../1-foundations/01-adders).

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `scrolling_message` | 56 | 112 | 0 | 0 | +6.13 ns | 258 MHz | passed |
| `ram_registers` | 2736 | 8192 | 0 | 0 | – | – | passed |
| `ram_lut` | 216 | 0 | 0 | 0 | – | – | passed |
| `ram_block` | 0 | 0 | 0.5 | 0 | – | – | passed |
<!-- results:end -->

One reset line costs you the whole memory block. If you really must clear a memory, write
zeros to one address after another.

Both ROMs of `scrolling_message` have a clocked read, so block RAM would fit. The table says 0: they are so small that Vivado
builds them from ordinary LUTs and does not spend a whole block on them.

## Try it yourself

1. Put your own message in `message.mem`. It must have exactly 32 characters, written as
   ASCII codes, one per line.
2. Make `ram_block` 2048 words deep. How many block RAMs does it need now? And `ram_lut`?
3. Add `(* ram_style = "block" *)` to the memory in `ram_lut.v` and read what synthesis says about it.

**Next:** [09 · UART](../09-uart)
