# 24 · High-level synthesis

What if you could write the edge filter of lesson 22 in C++, like any other program, and let a tool turn it into hardware? That tool exists. It is good at some things and bad at others, and after
lesson 22 you can judge that for yourself.

**Before this:** [22 · AXI4-Stream](../22-axi4-stream)

> [!NOTE]
> High-level synthesis (HLS) is part of **Vitis**, which the same installer offers as a separate choice. It is free for this chip too, but needs a lot more disk space. You can also just read this lesson: all the
> results are on this page.

## The idea

| | Verilog (lesson 22) | C++ (this lesson) |
|---|---|---|
| You describe | What happens in every clock cycle | What the result should be |
| Pipeline registers | You place them | The tool places them, to reach the clock you ask for |
| `valid` and `ready` | You write them | The tool adds them |
| The test | A testbench in Verilog | A C++ program, much faster to run |
| What you get | Exactly what you wrote | What the tool made of it. Read the report |

Look at both next to each other: [`edges.cpp`](hls/edges.cpp) and [`stream_edges.sv`](../22-axi4-stream/rtl/stream_edges.sv).

The C++ is not quite an ordinary program. Hints for the tool begin with `#pragma HLS`. The most important one is `PIPELINE II=1`: *begin with a new pixel in every clock cycle*. Here the tool would try that
even without being told, because it pipelines long loops by itself. The line makes the wish clear, and you get a message if it cannot be done. Hardware without a pipeline would finish one pixel before it looks at the next.

## Run it

With a mouse: start **Vitis**, open the `hls` folder as a workspace, choose **File** → **New Component** → **HLS**, and give it the configuration file `hls_config.cfg`. The *Flow* panel then has the four steps below as buttons.

As commands, in the `hls` folder:

```text
C:\AMDDesignTools\2025.2\Vitis\settings64.bat

vitis-run --mode hls --csim  --config hls_config.cfg --work_dir work
v++ -c --mode hls            --config hls_config.cfg --work_dir work
vitis-run --mode hls --cosim --config hls_config.cfg --work_dir work
vitis-run --mode hls --impl  --config hls_config.cfg --work_dir work
```

| Step | What happens |
|---|---|
| `csim` | Compiles the C++ and runs it as a normal program. Takes seconds. Get the algorithm right here |
| `v++ -c` | Makes Verilog out of it, and a report |
| `cosim` | Runs the same test again, but with the Verilog in place of the C++ function |
| `impl` | Places and routes it with Vivado, to get real numbers |

## Who wins?

<!-- hls:start -->
Both do one pixel per clock cycle, and both were asked for 200 MHz:

| | Verilog, lesson 22 | C++, this lesson |
|---|---:|---:|
| Lines of code in `stream_edges.sv` and `edges.cpp`, counted by hand without comments and empty lines | 100 | 30 |
| LUTs | 106 | 316 |
| Flip-flops | 195 | 502 |
| Block RAM | 1 | 1 |
| Setup slack at 5 ns | +0.34 ns | +0.35 ns |

The C++ version is several times larger. Part of that is a small AXI4-Lite port, which it has and the other one has not: a processor uses it to start the filter and to tell it the height of the picture. For
a filter that you need tomorrow, that is a good trade. For one that you need forty times on the same chip, it is not.

Look at the report after step 2 as well. HLS *estimated* that it would miss 200 MHz. After place and route it does not. Estimates come early and are careful. Only `impl` tells the truth.
<!-- hls:end -->

## When to use it

HLS shines when the *algorithm* is complicated and changes often: filters, pictures, matrices, machine learning. It does not help where the exact clock cycle matters: a UART, a memory controller, a processor.
Many teams mix both. The result of HLS is an ordinary IP block with AXI ports, ready for a block design (lesson 23).

And one warning. C++ hides the hardware, but it does not remove it. Whoever does not know what a pipeline, a block RAM and a port are gets slow and huge circuits without knowing why. That is why this lesson comes after 24 others.

## Try it yourself

1. Write `#pragma HLS PIPELINE off` in place of `#pragma HLS PIPELINE II=1`, and run step 2 again. How many clock cycles does one picture take now? Guess whether the slow version is at least smaller, and then look at the LUTs and flip-flops in the report.
2. Ask for a clock of 3 ns in `hls_config.cfg`. How does the *latency* change?
3. Open the Verilog that the tool made, in `work/hls/syn/verilog`. Can you find the two line memories?

<details><summary>Answer to 1</summary>

About six times as many. Look at the table of loops in the report: the pipeline is not gone. The tool now pipelines the small loop *inside*, the one that goes through the three lines of the square. It makes three rounds for each pixel, and a
new round can only begin every second cycle. And the result is *not* smaller: according to the estimates in the report it even needs more LUTs and flip-flops. Slower does not always mean cheaper, and a tool can still surprise you, so read its report.
</details>

**Next:** [25 · Dynamic Function eXchange](../25-dynamic-function-exchange)
