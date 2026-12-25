# 22 · AXI4-Stream

A processor uses addresses. A camera does not: it just sends one pixel after another. **AXI4-Stream** is made for that. You will build a filter that finds the edges in a picture while the picture
flows through, and that copes when the next block says "not now".

**Before this:** [21 · AXI4-Lite peripheral](../21-axi4-lite-peripheral)

| Into the filter | Out of the filter |
|---|---|
| ![Camera](images/camera.png) | ![Edges](images/edges.png) |

Both pictures come from the simulation. The testbench draws the scene, sends it through the hardware and saves what comes out.

## The idea

A stream is one valid/ready handshake with data, plus two marks. In general, `tlast` ends a *packet*, and `tuser` is free for anything. For pictures there is a custom, and all of AMD's video blocks follow it: `tlast` marks the
last pixel of a line, and `tuser` the first pixel of a picture.

To find an edge at one pixel you need its eight neighbours, so also the lines above it. The chip does not store the picture. It keeps **two lines** in small memories, and a 3 × 3 square slides over
the pixels as they come:

```mermaid
flowchart LR
    p[pixels] --> r[stream register] --> w["3 x 3 square"]
    r --> a["memory: one line up"] --> w
    a --> b["memory: two lines up"] --> w
    w --> g[differences left-right<br>and up-down] --> o[edges]
```

## Saying "not now"

The receiver may drop `ready` at any time. This is called **back-pressure**. Then the whole pipeline must stand still, without losing or repeating a pixel. One signal, `move`, does it:

```verilog
assign move = !m_axis_tvalid || m_axis_tready;    // the output is free, or is being taken
```

But `move` depends on the receiver's `ready`, which depends on the next receiver, and so on. In a chain of ten blocks that path gets too long. [`stream_register.sv`](../../common/rtl/stream_register.sv) cuts it.
It needs room for *two* words: when the receiver stops, the sender hears about it one cycle later, and by then another word is on its way.

## Simulate

Open [`vivado/22-axi4-stream.xpr`](vivado). The first picture runs without a pause. Then the receiver starts to refuse, and in the third picture the sender has gaps as well.

**Find the bug:** make `sim_bug` active. The first picture is perfect. The second is not.

<details><summary>Answer</summary>

One step of the pipeline does not look at `move`. While everything else stands still, the square keeps sliding. Always test a stream with random stalls. Without them, this test would have passed.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `stream_edges` | 106 | 195 | 1 | 0 | +0.34 ns | 215 MHz | passed |
<!-- results:end -->

At 200 million pixels per second, this could take a full HD picture (1920 × 1080) more than 90 times a second.

## Try it yourself

1. Replace the numbers in the square: all ones, divided by nine, makes a blur. (Divide by eight. It is close, and free.)
2. The result is shifted by one pixel. Correct it, and think about what must happen at the end of a line.
3. Put two filters in a row, a blur and then the edges, and check that the stalls still work.
4. Vivado has a ready-made tester for this bus, the **AXI4-Stream Verification IP**, in the *IP Catalog*. Double-click it, press **OK** and then **Skip**. Now it is in *Sources*, under **IP Sources**. Right-click it there → **Open IP Example Design**.

**Next:** [23 · MicroBlaze V](../23-microblaze-v)
