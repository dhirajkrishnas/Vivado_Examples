# 14 · Timing closure

The simulation passes, and the build says −8 ns. What now? In this lesson you take one design from failing to passing,
the way it is done at work: find the slowest path, understand it, change the structure, measure again.

**Before this:** [13 · Clocking](../13-clocking)

## The idea

The job: find the largest of 16 numbers, and where it is. A new set arrives in **every** cycle of a 200 MHz clock, so there are 5 ns between registers.

A path is slow for one of two reasons:

- **Too much logic** between two registers. The timing report calls it *logic levels*. The cure is a better structure, or more registers.
- **Too much distance.** The report shows it as *net delay*. The cure is placement, or fewer places to go.

Always look before you change anything. Guessing takes longer.

## Three attempts

| File | Structure | Comparisons in a row |
|---|---|---:|
| [`peak_chain.sv`](rtl/peak_chain.sv) | "Look at each one and keep the best", like software | 15 |
| [`peak_tree.sv`](rtl/peak_tree.sv) | A knockout tournament | 4 |
| [`peak_pipelined.sv`](rtl/peak_pipelined.sv) | The tournament, with registers after every round | 1 |

All three make 15 comparisons. Only the arrangement differs.

## Simulate

Open [`vivado/14-timing-closure.xpr`](vivado). One testbench feeds the same 5000 sets to all three designs. They
answer after 2, 2 and 5 cycles:

![Three designs, one answer](images/latency.svg)

**Find the bug:** make `sim_bug` active. The first answer is wrong, and the others are nearly right. What does that tell you?

<details><summary>Answer</summary>

`out_valid` comes one cycle too early. The data takes five steps, and `valid` takes only four. When you add a pipeline stage,
*everything* that belongs to the data must get one too. This is the most common pipelining bug there is.
</details>

## Close the timing

Launch the three implementation runs in **Design Runs**:

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `peak_chain` | 411 | 211 | 0 | 0 | -17.49 ns | 44 MHz | **failed** |
| `peak_tree` | 369 | 212 | 0 | 0 | -6.64 ns | 86 MHz | **failed** |
| `peak_pipelined` | 189 | 400 | 0 | 0 | +1.21 ns | 264 MHz | passed |
<!-- results:end -->

Work through them in this order.

1. Open the implemented design of `peak_chain`. **Report Timing Summary** → double-click the worst path. Count the logic levels. Right-click the path → **Schematic**. You can see the loop, unrolled.
2. Do the same for `peak_tree`. The same amount of logic, far fewer levels, and still not enough.
3. `peak_pipelined` passes. Look at the price: more flip-flops, and three more cycles until the answer comes.

**Latency** is how long one answer takes. **Throughput** is how many answers you get per second. The pipeline makes latency slightly longer
in cycles, and lets the throughput be what the task needs. In an FPGA the extra flip-flops are often free: every LUT has two beside it.

### The other failure: hold

Everything above is about **setup**: the signal comes too *late* for the next clock edge. The report has a second number, the **hold slack** (WHS).
It is negative when a signal comes too *early*: the new value runs through and replaces the old one before the next register has caught it.

Both registers do this at the *same* clock edge, so the clock period is not part of the sum. A slower clock cures a setup failure, but **never** a hold failure.
A chip with a hold failure may not work at any speed. Normally Vivado repairs hold by itself, by making short wires longer. If it cannot, look for
a clock made with logic, two clocks that are not really in step, or a wrong constraint.

### The checklist

1. Are the constraints right? A wrong one makes you fix a problem that does not exist, or hides one that does.
2. After synthesis, are there paths with too many logic levels? Fix them in the code. No setting will.
3. Only then try the settings, such as other strategies ([lesson 16](../16-strategies-and-floorplanning)).

## Try it yourself

1. Put registers after every *second* round only. Is 200 MHz still possible? What do you save?
2. How fast can the pipelined version go? Change the period in [`measure.xdc`](constraints/measure.xdc) step by step. Asking for more often gives you more, up to a point.
3. Turn on **retiming** (`-retiming` in the synthesis settings) for `peak_tree` with three empty register stages at its output. Does Vivado move them for you?

**Next:** [15 · Clock-domain crossing](../15-clock-domain-crossing)
