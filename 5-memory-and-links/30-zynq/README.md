# 30 · Zynq

In lesson 23 you built a processor out of FPGA logic. A **Zynq** chip already contains one: two ARM cores that run Linux, on the same piece of silicon as an FPGA. Here the processor
hands a picture to your edge filter from lesson 22 and gets it back, without touching a single pixel itself.

**Before this:** [22 · AXI4-Stream](../../4-systems/22-axi4-stream), [23 · MicroBlaze V](../../4-systems/23-microblaze-v)

> [!NOTE]
> This lesson is for the **PYNQ-Z2**, and fits the Arty Z7-20 and PYNQ-Z1 as well. Vivado needs the *Zynq-7000* device files: **Help** → **Add Design Tools or Devices**.
> The simulation needs no board.

## The idea

| | PS, *processing system* | PL, *programmable logic* |
|---|---|---|
| What it is | Two ARM cores, memory controller, USB, Ethernet. Fixed | An Artix-7 FPGA |
| Good at | Files, networks, decisions | The same work on millions of pixels |
| You bring | A program | A design |

They talk through AXI, over doors that you open or leave shut:

| Door | Direction | Used here for |
|---|---|---|
| **GP0**, general purpose | The processor reads and writes your registers | Commands |
| **HP0**, high performance | Your logic reads and writes the memory | Pixels |

A processor that copies every pixel through GP0 is slow and has no time for anything else. So a block called **DMA** (*direct memory access*) does the carrying. The processor only says: "3072 bytes, from here to there."

```mermaid
flowchart LR
    cpu[ARM cores] -->|"GP0: commands"| dma[AXI DMA]
    mem[(memory)] -->|"HP0: picture"| dma
    dma -->|"HP0: edges"| mem
    dma -->|stream| filter[picture_filter] -->|stream| dma
```

## The design

| File | What it does |
|---|---|
| [`system.bd`](bd/system/system.bd) | The block design: processing system, DMA and the buses |
| [`picture_filter.sv`](rtl/picture_filter.sv) | The filter of lesson 22, plus counters that translate between it and the DMA |
| [`zynq_board.sv`](rtl/zynq_board.sv) | Connects both |
| [`block_design.tcl`](tcl/block_design.tcl) | The block design as a script |

## Draw it yourself

1. **Create Block Design**, then add *ZYNQ7 Processing System* and click **Run Block Automation**. Its memory and fixed pins get connected.
2. Double-click it. Under *PS-PL Configuration*, open **HP Slave AXI Interface** → *S AXI HP0*.
3. Add *AXI Direct Memory Access*. Switch **Scatter Gather** off, set the width of the length register to 23 bits and the stream to 8 bits.
4. Click **Run Connection Automation** and tick everything. Look at the buses that appear, and at the *Address Editor*.
5. Right-click `M_AXIS_MM2S` and `S_AXIS_S2MM` of the DMA → **Make External**. The filter goes between them. Rename the two new ports to `to_filter` and `from_filter`, because [`zynq_board.sv`](rtl/zynq_board.sv) uses these names.
   Click `from_filter` and switch on *TLAST* and *TKEEP* in its properties.
6. The filter needs a clock and a reset. Right-click an empty place → **Create Port**, and make two outputs: `clk`, of type *Clock*, and `resetn`, of type *Reset*. Connect them to `FCLK_CLK0` of the processing system and to
   `peripheral_aresetn` of the *Processor System Reset* block.
7. **Validate Design**. Then compare your drawing with `system.bd`.

## Simulate

Open [`vivado/30-zynq.xpr`](vivado). In a simulation, Vivado puts a **verification IP** in the place of the ARM cores. It runs no program, but it has a memory and real AXI doors. The testbench plays
the software: it draws a picture in the memory, writes six registers of the DMA, waits, and checks every pixel of the result.

**Find the bug:** make `sim_bug` active. Every pixel goes through the filter, and it still fails: *the DMA is still waiting*. For what?

<details><summary>Answer</summary>

`tlast` is missing on the way back. The DMA counts the bytes, but it also waits for the mark that says "this was the last one". Without it, the DMA never reports that it has finished. If
your software hangs in `wait()`, look here first.
</details>

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `zynq_board` | 2574 | 3559 | 3 | 0 | +1.00 ns | 111 MHz | passed |
<!-- results:end -->

The processor itself does not appear in this table. It costs no LUTs, because it is not made of them. Compare that with lesson 23.

**On a board** (nobody has tried this yet): a Zynq starts its processor first, and the processor loads the FPGA. The easiest way is [PYNQ](http://www.pynq.io), a Linux with Python. Copy the bitstream as `zynq_board.bit`, the
description of the block design (`system.hwh`, which Vivado puts into `bd/system/hw_handoff`) as `zynq_board.hwh`, and [`edges.py`](software/edges.py) to the board. Only the administrator (`root`) may load a new design into the FPGA. The Jupyter notebooks of PYNQ already run as `root`,
so paste the program into one. From a terminal, become `root` first with `sudo -i`. This is the heart of it:

```python
overlay.dma.recvchannel.transfer(target)
overlay.dma.sendchannel.transfer(source)
overlay.dma.recvchannel.wait()
```

It also does the same work in software and prints both times. The memory settings in the block design do not matter here, because PYNQ has set up the memory before your design is loaded. They do matter for software from Vitis.

## The bigger relatives

**Zynq UltraScale+** has four 64-bit ARM cores and a faster FPGA. **Versal** adds hundreds of small vector processors and a network on the chip. The ideas are the same: a processor that decides, logic that does the
heavy work, and DMA between them. They need far more memory than the computer this course was tested on, so they are not part of it.

## Try it yourself

1. Let the software write a threshold: edges below it become 0. You need a register, so take the AXI4-Lite slave of lesson 21.
2. Connect the interrupt outputs of the DMA to `IRQ_F2P` of the processing system, so that the program can sleep while it waits.
3. Widen the stream to 32 bits and filter four pixels per clock cycle. Which part becomes the bottleneck?

**Next:** [Projects](../../README.md#projects)
