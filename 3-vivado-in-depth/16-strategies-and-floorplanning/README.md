# 16 · Strategies and floorplanning

The same source code can give you a smaller chip, a faster one, or one that fails. It depends on what you ask Vivado to try. Here you build one design in
five ways and learn which knobs are worth turning, and when.

**Before this:** [15 · Clock-domain crossing](../15-clock-domain-crossing)

## The design

[`chacha_block.sv`](rtl/chacha_block.sv) is the core of **ChaCha20**, the cipher behind a good part of the encrypted web. From a key and a counter it makes 512 bits that look
random. It repeats one round 20 times, and [one round](rtl/chacha_quarter_round.sv) is nothing but additions, XORs and rotations, four after another. That long chain is what makes it slow.

```mermaid
flowchart LR
    i[key, counter, nonce] --> s[512-bit state] --> r[4 quarter rounds side by side] -->|20 times| s
    s --> a[+ the first state] --> o[512-bit block]
```

> A teaching design. Nobody has reviewed it for use as real security.

## Simulate

Open [`vivado/16-strategies-and-floorplanning.xpr`](vivado). The test uses two answers printed in the standard, [RFC 8439](https://www.rfc-editor.org/rfc/rfc8439), and then
50 random blocks against a model written like software. If the standard has published answers, always use them: your own model may contain your own misunderstanding.

**Find the bug:** make `sim_bug` active. All the bits look random, as they should. They are just the wrong ones.

<details><summary>Answer</summary>

After a diagonal round, the rows must be turned *back*. The buggy file turns them the same way again. Look at the sign in `(col - row + 4) % 4`.
A wrong cipher looks exactly as random as a right one, so only a known answer can catch it.
</details>

## Five builds

In **Design Runs**, launch the implementation runs one after another:

| Run | What is different |
|---|---|
| `impl_1` | Nothing: Vivado's defaults |
| `impl_small` | Synthesis strategy *Flow_AreaOptimized_high* |
| `impl_fast` | Synthesis strategy *Flow_PerfOptimized_high* |
| `impl_explore` | Implementation strategy *Performance_Explore*, which tries harder at every step |
| `impl_corner` | A **Pblock** keeps everything in one corner of the chip |

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `chacha_block` | 1855 | 1430 | 0 | 0 | -3.55 ns | 87 MHz | **failed** |
| `small` | 1781 | 1427 | 0 | 0 | -4.22 ns | 82 MHz | **failed** |
| `fast` | 1851 | 1434 | 0 | 0 | -4.32 ns | 81 MHz | **failed** |
| `explore` | 1841 | 1444 | 0 | 0 | -3.46 ns | 87 MHz | **failed** |
| `corner` | 1855 | 1428 | 0 | 0 | -4.02 ns | 83 MHz | **failed** |
<!-- results:end -->

All five fail, on purpose. The constraint asks for 125 MHz, more than this design can reach, because Vivado stops trying as soon as it has met the goal. So compare the *speed limit*:

- The five are within a tenth of each other. A strategy is the last few percent, not a cure.
- The strategy with "Perf" in its name is not the fastest. Names are intentions. Only a measurement counts, and it can come out differently for the next design.
- The smallest version saves only a few LUTs, because this design is nearly all additions, and those cannot be shared.

In [lesson 14](../14-timing-closure), changing the *structure* made the design several times faster. That is always the first thing to try.

To make your own run: the **+** button in Design Runs, then pick a strategy. Runs keep their results, so you can always go back.

## Floorplanning

Open the implemented design of `impl_1` and look at the **Device** view. Then do the same for `impl_corner`, whose
[constraint](constraints/floorplan.xdc) draws a box around the logic. Vivado mostly places better than people do, so a Pblock is rarely a way to go faster. Use it

- to keep two parts of a big design apart, so that one does not disturb the other,
- to pull a block close to the pins or memories that it talks to,
- because you must, in [Dynamic Function eXchange](../../4-systems/25-dynamic-function-exchange).

## Attributes

A strategy acts on the whole design. An attribute acts on one signal, right in the code:

| Attribute | What it does |
|---|---|
| `(* ram_style = "block" *)` | Which kind of memory ([lesson 08](../../2-building-blocks/08-memories)) |
| `(* use_dsp = "yes" *)` | Do this arithmetic in a DSP block |
| `(* max_fanout = 50 *)` | Copy the register if it drives more than 50 inputs |
| `(* keep = "true" *)` | Do not optimise this signal away |
| `(* fsm_encoding = "one_hot" *)` | How to number the states ([lesson 06](../../1-foundations/06-combination-lock)) |

## Try it yourself

1. Put a register in the middle of the quarter round and use two cycles per round. How much faster can the clock be? Is a block done sooner?
2. Do two rounds per cycle at half the clock speed. Which version makes more bits per second for its size?
3. Make the Pblock so small that the design only just fits. What happens to the timing?

**Next:** [17 · Power and gate-level simulation](../17-power-and-gate-level-simulation)
