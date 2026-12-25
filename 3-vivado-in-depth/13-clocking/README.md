# 13 · Clocking

In lesson 11 one pixel lasted four clock cycles. That worked because 25 is a quarter of 100. An 800 × 600 picture needs 40 million pixels
a second, and 100 cannot be divided by a whole number to give 40. So you need a new clock, and with it come three questions:
how to make it, when to trust it, and how to start everything that uses it.

**Before this:** [12 · Constraints and I/O timing](../12-constraints-and-io-timing)

## The idea

Lesson 03 said: never divide a clock with logic. This is what to do instead. The chip has five **MMCMs**, blocks that
multiply a clock and divide it again:

```mermaid
flowchart LR
    c[100 MHz pin] --> v["VCO: x 10<br>1000 MHz"] --> d["/ 25"] --> b[clock buffer] --> r[40 MHz to all registers]
    v --> f[clock buffer] -->|feedback| v
```

An MMCM needs some time to settle. Until its `locked` output goes to 1, the new clock may be missing or wrong, so everything it drives must be held in
reset. That reset has two rules:

- It must **start** without waiting for a clock edge, because there may not be one.
- It must **end** in step with the clock. Otherwise some registers wake up one cycle before others.

![Reset](images/reset.svg)

## The design

| File | What it does |
|---|---|
| [`pixel_clock.v`](rtl/pixel_clock.v) | The MMCM and two clock buffers |
| [`reset_release.v`](../../common/rtl/reset_release.v) | Starts at once, ends in step. Three registers |
| [`svga_timing.v`](rtl/svga_timing.v) | Counts 1056 × 628 pixels |
| [`screen_board.v`](rtl/screen_board.v) | A test card: colour bars or a fine checkerboard |

`MMCME2_BASE` is a **primitive**: the name of a real block in the chip. Most of the time you would use the **Clocking Wizard**
from the *IP Catalog*, which does the arithmetic and writes the same thing for you.

## Simulate

Open [`vivado/13-clocking.xpr`](vivado). `reset_release_tb` stops the clock and tries the reset. `svga_timing_tb` measures a
whole picture. `pixel_clock_tb` uses Vivado's own model of the MMCM and measures the clock that comes out.

**Find the bug:** make `sim_bug` active. What happens when the clock stands still?

<details><summary>Answer</summary>

`or posedge async_rst` is missing, so the reset waits for a clock edge. Without a clock there is no reset. If the clock stops while
the design is running, the design freezes with its outputs in whatever state they were, and even the reset button does nothing.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `screen_board` | 37 | 40 | 0 | 0 | +20.10 ns | 204 MHz | passed |
<!-- results:end -->

You wrote no constraint for the 40 MHz clock. Vivado knows what an MMCM does and made one itself: open **Report Clocks** and look
for a period of 25 ns. Then open **Report Clock Networks** to see which clock feeds what.

## Try it yourself

1. In the *IP Catalog*, open the **Clocking Wizard** and ask for 40 MHz. Which multiplier and divider does it choose, and what jitter does it predict?
2. Ask it for 25.175 MHz, the exact VGA clock. How close can it get?
3. 1024 × 768 needs 65 MHz. Find a multiplier and divider. The multiplier may end in .125, .25 and so on.
4. Adapt the pretend monitor from [lesson 11](../../2-building-blocks/11-vga) to 800 × 600 and look at the test card.

**Next:** [14 · Timing closure](../14-timing-closure)
