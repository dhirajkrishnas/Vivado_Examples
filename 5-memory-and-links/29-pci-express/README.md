# 29 · PCI Express

Graphics cards, network cards and fast disks all talk to the processor in the same way: over **PCI Express**. In this lesson your FPGA becomes such a card. A program on the computer writes to an address, and an LED lights up.

**Before this:** [21 · AXI4-Lite peripheral](../../4-systems/21-axi4-lite-peripheral), [28 · High-speed transceivers](../28-high-speed-transceivers)

> [!NOTE]
> This lesson is for the **LiteFury**, which fits into the M.2 slot of a computer, where otherwise an SSD would sit.

## The idea

PCI Express is a small network inside the computer. It sends packets, and it has layers, as in the Ethernet lesson:

| Layer | Its job | Who does it here |
|---|---|---|
| Physical | 5 Gbit/s over two wires, 8b/10b code | The transceiver |
| Data link | A checksum and a number for every packet; send it again if it was damaged | A fixed block in the chip |
| Transaction | "Write this there." "What is here?" "This is the answer." | **You** |

The packets of the top layer are called **TLPs**:

| Packet | Meaning | Answer? |
|---|---|---|
| Memory write | "Write this value to that address" | None. The sender never learns whether it worked |
| Memory read | "What is at that address?" | A *completion*, with the data |

A read needs a **tag**: a number that the computer chooses. It asks many questions before the first answer comes back, and the tag tells it which answer belongs to which question.

At start-up the computer asks every card how much address space it needs, and gives it an address. That request sits in the card's **BAR** (*base address register*). All of this happens inside the IP block.

## The design

| File | What it does |
|---|---|
| [`pcie_target.sv`](rtl/pcie_target.sv) | Reads packets, has four registers, sends completions |
| [`pcie_board.sv`](rtl/pcie_board.sv) | Connects it to the IP block *7 Series Integrated Block for PCI Express* |

Compare `pcie_target` with `axi_panel` from lesson 21. The registers are the same idea. Only the way to them is different: no wires for the address, but words in a packet.

One rule deserves attention: **every question needs an answer.** If a card stays silent, the processor waits, and with it the program, and sometimes the whole computer. So `pcie_target` also answers questions it does not understand,
with "I cannot do that".

## Simulate

Open [`vivado/29-pci-express.xpr`](vivado). The testbench is the computer. It writes single bytes, reads them back and also asks for things that the card cannot do.

**Find the bug:** make `sim_bug` active.

<details><summary>Answer</summary>

The card answers with tag 0 in place of the tag of the question. If the computer only ever asks one question at a time, and happens to give it the number 0, everything works.
</details>

The testbench speaks to `pcie_target` directly, not through the IP block. To see the complete link start up, with every step of the negotiation, right-click the IP block → **Open IP Example Design** and simulate that. It contains a model of the computer's side.

## Build

<!-- results:start -->
| Design | LUTs | Flip-flops | Block RAM | DSP | Setup slack | Speed limit | Checks |
|---|---:|---:|---:|---:|---:|---:|---|
| `pcie_board` | 468 | 900 | 8 | 0 | +0.44 ns | 281 MHz | passed |
<!-- results:end -->

**On a board** (nobody has tried this yet): the card must be awake before the computer looks for cards, about a tenth of a second after the power comes on. So the design must be in the flash memory of the card. With the normal settings, loading it
from there would take about ten seconds. The last lines of [`litefury.xdc`](constraints/litefury.xdc) should make it much faster.

1. **Generate Bitstream**. Then **Tools** → **Generate Memory Configuration File**: format *MCS*, size 16 MB, interface *SPIx4*, and load the `.bit` file at address 0.
2. Connect a JTAG cable. In the Hardware Manager, right-click the chip → **Add Configuration Memory Device**. The sample project of the card uses `s25fl256sxxxxxx0-spi-x1_x2_x4`.
3. Program it with the `.mcs` file. Then switch the computer *off* and on again: a restart alone does not load the FPGA from its flash.

Under Linux, `lspci -d 10ee:` then shows the card. If it does not, restart the computer without switching it off. The FPGA keeps its design, so if the card appears now,
it was probably too late before.

Find its address in the output of `lspci -v`, and use it here:

```text
sudo setpci -d 10ee: COMMAND=0x02          # allow access to the card's memory
sudo busybox devmem 0xf7c00000             # 0x50434945: the ID register
sudo busybox devmem 0xf7c00004 32 0x5      # two LEDs light up
```

## From here to a real product

Single reads and writes are slow, because the processor waits for each one. Real cards fetch and send their data by themselves. This is called **DMA**. AMD's IP block *DMA/Bridge Subsystem for PCI Express* (XDMA) does it, comes with
drivers for Linux, and gives you AXI ports (lessons 21 and 22) on the inside.

## Try it yourself

1. Add a register that counts how many questions were refused.
2. Support reads of two words. The answer gets longer: what changes in the header?
3. Create a block design with XDMA and a block RAM, and compare its size with this lesson.

**Next:** [30 · Zynq](../30-zynq)
